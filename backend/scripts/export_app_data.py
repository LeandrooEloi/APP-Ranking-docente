"""Exporta os dados calculados para o aplicativo funcionar sem backend.

Usa a própria API (TestClient) para que o app embutido mostre exatamente o que a API retornaria.
Uso: python scripts/export_app_data.py   ->  mobile/assets/data/app_data.json
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from fastapi.testclient import TestClient  # noqa: E402

from app.main import app  # noqa: E402

OUT = Path(__file__).resolve().parents[2] / "mobile" / "assets" / "data" / "app_data.json"
DETAILS = OUT.with_name("teacher_details.json")


def main():
    c = TestClient(app)

    def get(path, **params):
        r = c.get(path, params=params)
        r.raise_for_status()
        return r.json()

    ranking, page = [], 1
    while True:
        j = get("/ranking", dimension="geral", limit=100, page=page)
        ranking += j["data"]
        if page >= j["meta"]["pages"]:
            break
        page += 1

    details = {}
    for it in ranking:
        tid = it["id"]
        details[str(tid)] = {"profile": get(f"/teachers/{tid}")["data"],
                             "scores": get(f"/teachers/{tid}/scores")["data"]}

    data = {
        "overview": get("/analytics/overview")["data"],
        "departments": get("/departments")["data"],
        "methodology": get("/methodology")["data"],
        "sources": get("/sources")["data"],
        "ranking": ranking,
    }
    OUT.parent.mkdir(parents=True, exist_ok=True)
    dump = lambda o: json.dumps(o, ensure_ascii=False, separators=(",", ":"))  # noqa: E731
    OUT.write_text(dump(data), encoding="utf-8")
    DETAILS.write_text(dump(details), encoding="utf-8")  # lido só ao abrir um perfil
    print(f"{len(ranking)} docentes -> {OUT.name} ({OUT.stat().st_size / 1e6:.1f} MB), "
          f"{DETAILS.name} ({DETAILS.stat().st_size / 1e6:.1f} MB)")


if __name__ == "__main__":
    main()
