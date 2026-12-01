"""Recalcula notas, estrelas e posições a partir do banco.  Uso: python scripts/calculate_scores.py"""
import _common  # noqa: F401  (ajusta sys.path)

from app.database import SessionLocal, init_db
from app.services.scoring import calculate_all

if __name__ == "__main__":
    init_db()
    with SessionLocal() as db:
        print(calculate_all(db))
