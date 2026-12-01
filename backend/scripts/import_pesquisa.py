"""Importa INDICADORES DE PESQUISA.  Uso: python scripts/import_pesquisa.py [--file a.csv b.csv ...] [--offline]"""
from _common import make_import_script

from app.services.importers import pesquisa

if __name__ == "__main__":
    make_import_script(pesquisa, __doc__)
