"""Testes de integração: exigem o banco populado (python scripts/run_pipeline.py)."""
import pytest
from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def _data(r):
    assert r.status_code == 200, r.text
    return r.json()


@pytest.fixture(scope="module", autouse=True)
def _require_db():
    h = client.get("/health").json()["data"]
    if h["ranked"] == 0:
        pytest.skip("Banco vazio: execute scripts/run_pipeline.py")


def test_health():
    d = _data(client.get("/health"))["data"]
    assert d["status"] == "ok" and d["teachers"] > 0


def test_ranking_sorted_and_paginated():
    j = _data(client.get("/ranking?limit=10"))
    items = j["data"]
    assert len(items) == 10 and j["meta"]["total"] > 100
    scores = [i["final_score"] for i in items]
    assert scores == sorted(scores, reverse=True)
    assert [i["position"] for i in items] == list(range(1, 11))
    assert all(1 <= i["rating"] <= 5 for i in items)
    assert "external_id" not in items[0] and "siape" not in items[0]
    page2 = _data(client.get("/ranking?limit=10&page=2"))["data"]
    assert page2[0]["position"] == 11


@pytest.mark.parametrize("dim,field", [("ensino", "teaching_score"), ("pesquisa", "research_score"),
                                        ("extensao", "extension_score")])
def test_ranking_by_dimension(dim, field):
    items = _data(client.get(f"/ranking?dimension={dim}&limit=15"))["data"]
    vals = [i[field] for i in items]
    assert all(v is not None for v in vals) and vals == sorted(vals, reverse=True)
    assert all(i["score"] == i[field] for i in items)


def test_ranking_search_is_accent_insensitive_and_keeps_global_position():
    top = _data(client.get("/ranking?limit=1"))["data"][0]
    first = top["name"].split()[0].upper()
    items = _data(client.get(f"/ranking?search={first}"))["data"]
    hit = [i for i in items if i["id"] == top["id"]][0]
    assert hit["position"] == 1


def test_ranking_department_filter():
    deps = _data(client.get("/departments"))["data"]
    dep = deps[0]["name"]
    items = _data(client.get("/ranking", params={"department": dep, "limit": 100}))["data"]
    assert items and all(i["department"] == dep for i in items)


def test_invalid_params_use_standard_error():
    r = client.get("/ranking?dimension=xyz")
    assert r.status_code == 422 and r.json()["error"]["code"] == "validation_error"
    r = client.get("/ranking?limit=1000")
    assert r.status_code == 422


def test_teacher_profile_and_scores():
    top = _data(client.get("/ranking?limit=1"))["data"][0]
    p = _data(client.get(f"/teachers/{top['id']}"))["data"]
    assert p["score"]["ranking_position"] == 1 and "external_id" not in p
    pc = p["score"]["peer_comparison"]
    assert pc is not None and pc["ufrn_avg_final"] is not None and pc["percentile_top"] <= 1.0
    if pc["department"]:
        assert 1 <= pc["department_position"] <= pc["department_total"]
    s = _data(client.get(f"/teachers/{top['id']}/scores"))["data"]
    assert [d["key"] for d in s["dimensions"]] == ["ensino", "pesquisa", "extensao"]
    assert s["summary"]["final_score"] == pytest.approx(top["final_score"])


def test_partial_teacher_reports_missing_dimension():
    items = _data(client.get("/ranking?limit=100"))["data"]
    partial = next(i for i in items if i["is_partial"])
    s = _data(client.get(f"/teachers/{partial['id']}/scores"))["data"]
    miss = [d for d in s["dimensions"] if not d["available"]]
    assert miss and all(d["score"] is None and d["reason_unavailable"] for d in miss)
    assert s["summary"]["dimensions_missing"]


def test_teacher_not_found():
    r = client.get("/teachers/99999999")
    assert r.status_code == 404 and r.json()["error"]["code"] == "not_found"


def test_teachers_list_search():
    j = _data(client.get("/teachers?search=silva&limit=5"))
    assert j["meta"]["total"] > 0 and all("SILVA" in i["name"].upper() for i in j["data"])


def test_overview_consistency():
    o = _data(client.get("/analytics/overview"))["data"]
    assert sum(o["star_distribution"].values()) == o["evaluated_teachers"]
    assert sum(b["count"] for b in o["score_distribution"]) == o["evaluated_teachers"]
    assert o["total_teachers"] >= o["evaluated_teachers"] > 0
    assert 0 <= o["average_score"] <= 10


def test_methodology_and_sources():
    m = _data(client.get("/methodology"))["data"]
    assert sum(d["weight"] for d in m["dimensions"]) == pytest.approx(1.0)
    src = _data(client.get("/sources"))["data"]
    assert {s["key"] for s in src} >= {"docentes", "avaliacoes", "pesquisa", "extensao_atividades"}
    assert all(s["last_imported_at"] for s in src)
