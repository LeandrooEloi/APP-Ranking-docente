import logging

import pandas as pd
from sqlalchemy.orm import Session

from app.models import Teacher
from app.services.fetch import FetchResult, read_csv
from app.services.reports import ImportReport, save_report
from app.services.textutils import normalize_name

log = logging.getLogger("import")


def start_report(key: str, fr: FetchResult) -> ImportReport:
    rep = ImportReport(key=key, files=[p.name for p in fr.paths], source_url=fr.source_url,
                       dataset_updated_at=fr.dataset_updated_at, warnings=list(fr.warnings))
    return rep


def fail(db: Session, rep: ImportReport, message: str) -> ImportReport:
    rep.status = "erro"
    rep.warnings.append(message)
    log.error("[%s] %s", rep.key, message)
    save_report(db, rep)
    return rep


def name_index(db: Session) -> tuple[dict[str, int], set[str]]:
    """Mapa nome normalizado -> teacher_id apenas para nomes ÚNICOS; e o conjunto de nomes ambíguos."""
    seen: dict[str, list[int]] = {}
    for tid, nm in db.query(Teacher.id, Teacher.name_search).all():
        seen.setdefault(nm, []).append(tid)
    unique = {k: v[0] for k, v in seen.items() if len(v) == 1}
    ambiguous = {k for k, v in seen.items() if len(v) > 1}
    return unique, ambiguous


def to_number(series: pd.Series) -> pd.Series:
    """Converte textos numéricos (aceita vírgula decimal) em float; inválidos viram NaN."""
    return pd.to_numeric(series.astype("string").str.replace(",", ".", regex=False).str.strip(), errors="coerce")


def read_all(paths) -> list[tuple[str, pd.DataFrame]]:
    return [(p.name, read_csv(p)) for p in paths]


__all__ = ["start_report", "fail", "name_index", "to_number", "read_all", "normalize_name", "save_report"]
