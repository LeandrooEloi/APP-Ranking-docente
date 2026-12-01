"""Importa ATIVIDADES e PRODUTOS DE EXTENSÃO.
Uso: python scripts/import_extensao.py [--file atividades.csv] [--products produtos.csv] [--offline]"""
from _common import make_import_script

from app.services.importers import extensao

if __name__ == "__main__":
    make_import_script(extensao, __doc__, extra_args=[(("--products",), dict(nargs="+", help="CSV manual de produtos"))])
