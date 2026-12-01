"""Importa o conjunto DOCENTES.  Uso: python scripts/import_docentes.py [--file docentes.csv] [--offline]"""
from _common import make_import_script

from app.services.importers import docentes

if __name__ == "__main__":
    make_import_script(docentes, __doc__)
