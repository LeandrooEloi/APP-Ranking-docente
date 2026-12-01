"""Configurações centrais do backend."""
from datetime import datetime
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parents[2]
DATA_RAW = BASE_DIR / "data" / "raw"
DATA_PROCESSED = BASE_DIR / "data" / "processed"
REPORTS_DIR = DATA_PROCESSED / "reports"
DB_PATH = BASE_DIR / "data" / "ranking.db"
DATABASE_URL = f"sqlite:///{DB_PATH.as_posix()}"

CKAN_API = "https://dados.ufrn.br/api/3/action/package_show"
HTTP_TIMEOUT = 120

CURRENT_YEAR = datetime.now().year

# Fontes oficiais (slug do conjunto de dados no portal CKAN da UFRN).
SOURCES = {
    "docentes": {
        "name": "Docentes",
        "slug": "docentes",
        "portal": "https://dados.ufrn.br/dataset/docentes",
    },
    "avaliacoes": {
        "name": "Avaliação de Docência",
        "slug": "avaliacoes-de-docencia",
        "portal": "https://dados.ufrn.br/dataset/avaliacoes-de-docencia",
    },
    "pesquisa": {
        "name": "Indicadores de Pesquisa",
        "slug": "indicadores-de-pesquisa",
        "portal": "https://dados.ufrn.br/dataset/indicadores-de-pesquisa",
    },
    "extensao_atividades": {
        "name": "Atividades de Extensão",
        "slug": "atividades-de-extensao",
        "portal": "https://dados.ufrn.br/dataset/atividades-de-extensao",
    },
    "extensao_produtos": {
        "name": "Produtos de Extensão",
        "slug": "produtos-de-extensao",
        "portal": "https://dados.ufrn.br/dataset/produtos-de-extensao",
    },
}
