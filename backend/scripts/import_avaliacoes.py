"""Importa AVALIAÇÃO DE DOCÊNCIA.  Uso: python scripts/import_avaliacoes.py [--file avaliacaodocencia.csv] [--offline]"""
from _common import make_import_script

from app.services.importers import avaliacoes

if __name__ == "__main__":
    make_import_script(avaliacoes, __doc__)
