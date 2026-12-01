"""Importador de AVALIAÇÃO DE DOCÊNCIA.

O CSV não possui SIAPE: só `id_docente` (interno do sistema acadêmico, que muda quando o docente
é recontratado) e o nome. O vínculo com o cadastro de docentes é feito pelo nome normalizado,
somente quando o nome é único no cadastro.
"""
import numpy as np
import pandas as pd
from sqlalchemy.orm import Session

from app.models import Teacher, TeachingEvaluation
from app.services.fetch import fetch_source, read_csv
from app.services.importers.common import fail, name_index, start_report, to_number
from app.services.reports import save_report
from app.services.textutils import normalize_name

NUMERIC = ["qtd_discentes", "postura_profissional_media", "atuacao_profissional_media", "autoavaliacao_aluno_media"]
REQUIRED = ["nome_docente", "ano", "periodo", "qtd_discentes", "postura_profissional_media",
            "atuacao_profissional_media"]


def _wmean(values: pd.Series, weights: pd.Series):
    mask = values.notna()
    if not mask.any():
        return np.nan
    return float(np.average(values[mask], weights=weights[mask]))


def run(db: Session, manual_files=None, offline=False):
    fr = fetch_source("avaliacoes", manual_files, offline)
    rep = start_report("avaliacoes", fr)
    if not fr.paths:
        return fail(db, rep, "Fonte AVALIAÇÃO DE DOCÊNCIA indisponível. Informe um CSV manualmente (--file).")
    if db.query(Teacher).count() == 0:
        return fail(db, rep, "Importe DOCENTES antes das avaliações.")

    df = read_csv(fr.paths[0])
    rep.read = len(df)
    absent = [c for c in REQUIRED if c not in df.columns]
    if absent:
        return fail(db, rep, f"Colunas obrigatórias ausentes: {absent}")
    rep.track_missing(df, NUMERIC)

    for c in NUMERIC + ["ano", "periodo"]:
        df[c] = to_number(df[c])
    if "id_turma" in df.columns:
        dup = df.duplicated(["id_docente", "id_turma", "ano", "periodo"], keep="first")
        rep.reject("avaliação de turma duplicada", int(dup.sum()))
        df = df[~dup]

    invalid = (df["ano"].isna() | df["periodo"].isna() | df["nome_docente"].isna()
               | df["qtd_discentes"].isna() | (df["qtd_discentes"] <= 0)
               | (df["postura_profissional_media"].isna() & df["atuacao_profissional_media"].isna()))
    rep.reject("sem discentes/nota/período válidos", int(invalid.sum()))
    df = df[~invalid].copy()
    out_of_scale = ((df["postura_profissional_media"] < 0) | (df["postura_profissional_media"] > 10)
                    | (df["atuacao_profissional_media"] < 0) | (df["atuacao_profissional_media"] > 10))
    rep.reject("nota fora da escala 0-10", int(out_of_scale.sum()))
    df = df[~out_of_scale].copy()

    # Vínculo por nome único
    idx, ambiguous = name_index(db)
    df["nn"] = df["nome_docente"].map(normalize_name)
    df["teacher_id"] = df["nn"].map(idx)
    is_amb = df["nn"].isin(ambiguous)
    rep.reject("nome ambíguo (homônimos no cadastro)", int(is_amb.sum()))
    nomatch = df["teacher_id"].isna() & ~is_amb
    rep.reject("docente não consta no cadastro de docentes ativos", int(nomatch.sum()))
    df = df[df["teacher_id"].notna()].copy()
    df["teacher_id"] = df["teacher_id"].astype(int)

    rows = []
    for (tid, year, period), g in df.groupby(["teacher_id", "ano", "periodo"]):
        w = g["qtd_discentes"]
        rows.append(dict(
            teacher_id=int(tid), year=int(year), period=int(period),
            classes_count=len(g), students_count=int(w.sum()),
            professional_posture=_wmean(g["postura_profissional_media"], w),
            professional_performance=_wmean(g["atuacao_profissional_media"], w),
            student_self_evaluation=_wmean(g["autoavaliacao_aluno_media"], w),
        ))
    for r in rows:  # NaN -> None
        for k in ("professional_posture", "professional_performance", "student_self_evaluation"):
            if r[k] is not None and np.isnan(r[k]):
                r[k] = None

    db.query(TeachingEvaluation).delete()
    db.bulk_insert_mappings(TeachingEvaluation, rows)
    db.commit()
    rep.imported = len(df)
    rep.notes.append(f"{len(rows)} registros agregados (docente/ano/período) para "
                     f"{len({r['teacher_id'] for r in rows})} docentes.")
    save_report(db, rep)
    return rep
