"""API do Ranking Docente UFRN.  Execução: uvicorn app.main:app --host 0.0.0.0 --port 8000"""
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.core.errors import register_handlers
from app.database import init_db
from app.routes import analytics, meta, ranking, teachers

app = FastAPI(
    title="Ranking Docente UFRN",
    version="1.0.0",
    description="API REST com ranking de docentes da UFRN calculado a partir de dados abertos "
                "(dados.ufrn.br). Projeto acadêmico: não é um ranking oficial da universidade.",
)
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["GET"], allow_headers=["*"])
register_handlers(app)
init_db()

for r in (meta.router, ranking.router, teachers.router, analytics.router):
    app.include_router(r)
