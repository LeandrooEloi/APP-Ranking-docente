"""Importador de INDICADORES DE PESQUISA (Lattes). Vínculo com docentes pelo SIAPE (identificador oficial)."""
import pandas as pd
from sqlalchemy.orm import Session

from app.core.methodology import RESEARCH_NON_INDICATOR_COLUMNS, RESEARCH_WEIGHTS
from app.models import ResearchIndicator, Teacher
from app.services.fetch import fetch_source, read_csv
from app.services.importers.common import fail, start_report, to_number
from app.services.reports import save_report


def run(db: Session, manual_files=None, offline=False):
    fr = fetch_source("pesquisa", manual_files, offline)
    rep = start_report("pesquisa", fr)
    if not fr.paths:
        return fail(db, rep, "Fonte INDICADORES DE PESQUISA indisponível. Informe CSVs manualmente (--file).")
    if db.query(Teacher).count() == 0:
        return fail(db, rep, "Importe DOCENTES antes dos indicadores de pesquisa.")

    frames = []
    for p in fr.paths:
        f = read_csv(p)
        f["__arquivo"] = p.name
        frames.append(f)
    df = pd.concat(frames, ignore_index=True)
    rep.read = len(df)
    if not {"siape", "ano"} <= set(df.columns):
        return fail(db, rep, "Colunas 'siape' e 'ano' são obrigatórias.")

    indicator_cols = [c for c in df.columns if c not in RESEARCH_NON_INDICATOR_COLUMNS and c != "__arquivo"]
    unknown = [c for c in indicator_cols if c not in RESEARCH_WEIGHTS]
    if unknown:
        rep.warnings.append(f"Indicadores sem peso definido (ignorados no cálculo): {unknown}")
    rep.track_missing(df, ["siape", "ano"] + indicator_cols)

    df["siape"] = df["siape"].astype("string").str.strip()
    df["ano"] = to_number(df["ano"])
    bad = df["siape"].isna() | df["ano"].isna()
    rep.reject("siape ou ano ausente", int(bad.sum()))
    df = df[~bad].copy()
    for c in indicator_cols:
        df[c] = to_number(df[c]).fillna(0)

    dup = df.duplicated(["siape", "ano"], keep="first")
    n_dup = int(dup.sum())
    if n_dup:
        rep.reject("registro duplicado (mesmo SIAPE e ano; ex.: arquivo de 2010 repete o de 2011)", n_dup)
    df = df[~dup]

    neg = (df[indicator_cols] < 0).any(axis=1)
    rep.reject("quantidade negativa", int(neg.sum()))
    df = df[~neg]

    teachers = {t.external_id: t.id for t in db.query(Teacher.external_id, Teacher.id).all()}
    df["teacher_id"] = df["siape"].map(teachers)
    nomatch = df["teacher_id"].isna()
    rep.reject("SIAPE não consta no cadastro de docentes", int(nomatch.sum()))
    df = df[~nomatch].copy()
    df["teacher_id"] = df["teacher_id"].astype(int)

    long = df.melt(id_vars=["teacher_id", "ano"], value_vars=indicator_cols,
                   var_name="indicator_type", value_name="quantity")
    long = long[long["quantity"] > 0]
    rows = [dict(teacher_id=int(r.teacher_id), year=int(r.ano), indicator_type=r.indicator_type,
                 quantity=int(r.quantity)) for r in long.itertuples()]

    db.query(ResearchIndicator).delete()
    db.query(Teacher).update({Teacher.has_research_data: False})
    db.bulk_insert_mappings(ResearchIndicator, rows)
    covered = set(df["teacher_id"])
    if covered:
        db.query(Teacher).filter(Teacher.id.in_(covered)).update({Teacher.has_research_data: True})
    db.commit()
    rep.imported = len(df)
    rep.notes.append(f"{len(rows)} indicadores (quantidade > 0) para {len(covered)} docentes; "
                     f"anos {int(df['ano'].min())}-{int(df['ano'].max())}.")
    save_report(db, rep)
    return rep
