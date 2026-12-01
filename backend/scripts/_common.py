"""Utilitários dos scripts de linha de comando."""
import argparse
import logging
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from app.database import SessionLocal, init_db  # noqa: E402


def make_import_script(module, description, extra_args=None):
    parser = argparse.ArgumentParser(description=description)
    parser.add_argument("--file", nargs="+", help="CSV(s) local(is) para importação manual (ignora o portal)")
    parser.add_argument("--offline", action="store_true", help="não acessa o portal; usa data/raw")
    for a in extra_args or []:
        parser.add_argument(*a[0], **a[1])
    args = parser.parse_args()
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
    init_db()
    with SessionLocal() as db:
        kwargs = dict(manual_files=args.file, offline=args.offline)
        if extra_args:
            kwargs["manual_products"] = getattr(args, "products", None)
        rep = module.run(db, **kwargs)
    d = rep.to_dict()
    print(f"[{d['fonte']}] status={d['status']} lidos={d['registros_lidos']} "
          f"importados={d['registros_importados']} rejeitados={d['registros_rejeitados']}")
    for k, v in d["motivos_rejeicao"].items():
        print(f"   - rejeitados: {k}: {v}")
    for w in d["avisos"] + d["observacoes"]:
        print(f"   * {w}")
    return rep
