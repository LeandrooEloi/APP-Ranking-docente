# Backend — Ranking Docente UFRN

API FastAPI + pipeline de dados. Documentação completa na [raiz do projeto](../README.md) e em [METODOLOGIA.md](../METODOLOGIA.md).

```bash
pip install -r requirements.txt
python scripts/run_pipeline.py            # baixa (CKAN), importa e calcula. --offline usa data/raw
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000
python -m pytest
```

Swagger: http://localhost:8000/docs · Relatórios de importação: `data/processed/reports/`.
Importação manual de CSV: `python scripts/import_docentes.py --file caminho.csv` (idem para as demais fontes).
