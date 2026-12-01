"""Executa todo o pipeline: importa as 5 fontes (uma falha não interrompe as demais) e calcula o ranking.

Uso: python scripts/run_pipeline.py [--offline]
"""
import argparse
import logging

import _common  # noqa: F401

from app.database import SessionLocal, init_db
from app.services.importers import avaliacoes, docentes, extensao, pesquisa
from app.services.scoring import calculate_all

if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--offline", action="store_true", help="usa somente data/raw")
    args = ap.parse_args()
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
    init_db()
    with SessionLocal() as db:
        for mod in (docentes, avaliacoes, pesquisa, extensao):
            try:
                rep = mod.run(db, offline=args.offline)
                d = rep.to_dict()
                print(f"[{d['fonte']}] {d['status']}: importados={d['registros_importados']} "
                      f"rejeitados={d['registros_rejeitados']}")
            except Exception as exc:  # não interrompe as demais fontes
                db.rollback()
                logging.exception("Falha ao importar %s: %s", mod.__name__, exc)
        print("Cálculo:", calculate_all(db))
