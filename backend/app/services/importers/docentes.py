"""Importador do conjunto DOCENTES (identificação, lotação, formação, regime)."""
from sqlalchemy.orm import Session

from app.models import Teacher
from app.services.fetch import fetch_source, read_csv
from app.services.importers.common import fail, start_report
from app.services.reports import save_report
from app.services.textutils import clean_text, display_name, normalize_name

REQUIRED = ["siape", "nome"]
OPTIONAL = ["formacao", "tipo_jornada_trabalho", "vinculo", "categoria", "classe_funcional",
            "id_unidade_lotacao", "lotacao"]


def run(db: Session, manual_files=None, offline=False):
    fr = fetch_source("docentes", manual_files, offline)
    rep = start_report("docentes", fr)
    if not fr.paths:
        return fail(db, rep, "Fonte DOCENTES indisponível. Informe um CSV manualmente (--file).")

    df = read_csv(fr.paths[0])
    rep.read = len(df)
    missing_cols = [c for c in REQUIRED if c not in df.columns]
    if missing_cols:
        return fail(db, rep, f"Colunas obrigatórias ausentes no CSV: {missing_cols}")
    rep.track_missing(df, REQUIRED + [c for c in OPTIONAL if c in df.columns])

    df["siape"] = df["siape"].astype("string").str.strip()
    bad = df["siape"].isna() | df["nome"].isna()
    rep.reject("siape ou nome ausente", int(bad.sum()))
    df = df[~bad]
    dup = df.duplicated("siape", keep="first")
    rep.reject("SIAPE duplicado", int(dup.sum()))
    df = df[~dup]

    existing = {t.external_id: t for t in db.query(Teacher).all()}
    seen = set()
    for r in df.to_dict("records"):
        sid = r["siape"]
        seen.add(sid)
        t = existing.get(sid) or Teacher(external_id=sid)
        t.name = display_name(r["nome"])
        t.name_search = normalize_name(r["nome"])
        t.formation = clean_text(r.get("formacao"))
        t.workload = clean_text(r.get("tipo_jornada_trabalho"))
        t.bond = clean_text(r.get("vinculo"))
        t.category = clean_text(r.get("categoria"))
        t.functional_class = clean_text(r.get("classe_funcional"))
        t.department_id = clean_text(r.get("id_unidade_lotacao"))
        t.department = display_unit(r.get("lotacao"))
        t.active = True
        if t.id is None:
            db.add(t)
    for sid, t in existing.items():
        if sid not in seen:
            t.active = False
    db.flush()

    n_dups = df["nome"].map(normalize_name).duplicated(keep=False).sum()
    if n_dups:
        rep.notes.append(f"{int(n_dups)} docentes compartilham nome com outro (homônimos): não serão vinculados "
                         "às fontes que só possuem nome.")
    rep.imported = len(df)
    db.commit()
    save_report(db, rep)
    return rep


def display_unit(value):
    """Mantém siglas e padroniza caixa das unidades ('DEPARTAMENTO DE DIREITO' -> 'Departamento de Direito')."""
    s = clean_text(value)
    if not s:
        return None
    return display_name(s) if s.isupper() else s
