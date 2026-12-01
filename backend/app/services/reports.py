"""Relatórios de importação (JSON em data/processed/reports + tabela data_sources)."""
import json
from collections import Counter
from dataclasses import dataclass, field
from datetime import datetime

from sqlalchemy.orm import Session

from app.core.config import REPORTS_DIR, SOURCES
from app.models import DataSource


@dataclass
class ImportReport:
    key: str
    files: list[str] = field(default_factory=list)
    source_url: str = ""
    dataset_updated_at: str | None = None
    read: int = 0
    imported: int = 0
    rejected: Counter = field(default_factory=Counter)  # motivo -> quantidade
    missing_fields: dict = field(default_factory=dict)  # coluna -> nulos
    warnings: list[str] = field(default_factory=list)
    notes: list[str] = field(default_factory=list)
    status: str = "ok"
    executed_at: datetime = field(default_factory=datetime.now)

    @property
    def rejected_total(self) -> int:
        return sum(self.rejected.values())

    def reject(self, reason: str, n: int = 1):
        if n > 0:
            self.rejected[reason] += n

    def track_missing(self, df, columns):
        for c in columns:
            if c in df.columns:
                n = int(df[c].isna().sum())
                if n:
                    self.missing_fields[c] = n

    def to_dict(self) -> dict:
        return {
            "fonte": SOURCES[self.key]["name"], "chave": self.key, "status": self.status,
            "executado_em": self.executed_at.isoformat(timespec="seconds"),
            "arquivos": self.files, "url_origem": self.source_url,
            "dataset_atualizado_em": self.dataset_updated_at,
            "registros_lidos": self.read, "registros_importados": self.imported,
            "registros_rejeitados": self.rejected_total, "motivos_rejeicao": dict(self.rejected),
            "campos_ausentes": self.missing_fields, "avisos": self.warnings, "observacoes": self.notes,
        }


def save_report(db: Session, rep: ImportReport) -> None:
    REPORTS_DIR.mkdir(parents=True, exist_ok=True)
    stamp = rep.executed_at.strftime("%Y%m%d_%H%M%S")
    with open(REPORTS_DIR / f"{rep.key}_{stamp}.json", "w", encoding="utf-8") as f:
        json.dump(rep.to_dict(), f, ensure_ascii=False, indent=2)

    src = db.query(DataSource).filter_by(key=rep.key).one_or_none()
    if src is None:
        src = DataSource(key=rep.key, name=SOURCES[rep.key]["name"], source_url=rep.source_url or SOURCES[rep.key]["portal"])
        db.add(src)
    src.source_url = rep.source_url or src.source_url
    src.dataset_updated_at = rep.dataset_updated_at or src.dataset_updated_at
    src.last_imported_at = rep.executed_at
    src.records_imported = rep.imported
    src.records_rejected = rep.rejected_total
    src.status = rep.status
    src.notes = "; ".join(rep.warnings + rep.notes)[:500] or None
    db.commit()
