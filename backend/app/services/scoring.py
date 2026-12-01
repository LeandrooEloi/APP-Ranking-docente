"""Cálculo das notas por dimensão, da nota final, das estrelas e do ranking.

As funções `*_scores` e `combine` são puras (recebem DataFrames/Series) para facilitar os testes.
"""
from datetime import datetime

import numpy as np
import pandas as pd
from sqlalchemy.orm import Session

from app.core.config import CURRENT_YEAR
from app.core.methodology import (
    DIMENSION_WEIGHTS, EXTENSION_HALF_LIFE_YEARS, EXTENSION_PRODUCT_POINTS, RESEARCH_WEIGHTS,
    TEACHING_HALF_LIFE_YEARS, TEACHING_SHRINK_K, stars_for,
)
from app.models import ExtensionIndicator, ResearchIndicator, Teacher, TeacherScore, TeachingEvaluation


def percentile_score(points: pd.Series) -> pd.Series:
    """Converte pontos brutos em nota 0-10 pelo percentil (empates recebem o percentil médio)."""
    if points.empty:
        return points.astype(float)
    return points.rank(pct=True, method="average") * 10.0


def teaching_scores(ev: pd.DataFrame) -> tuple[pd.Series, float]:
    """ev: teacher_id, year, period, students_count, professional_posture, professional_performance.

    Retorna (nota 0-10 por docente, média geral usada no encolhimento).
    Nota = (Σ w·v + k·μ) / (Σ w + k), com v = média(postura, atuação) do semestre,
    w = discentes × 0,5^(idade/meia-vida) e μ = média geral ponderada.
    """
    if ev.empty:
        return pd.Series(dtype=float), float("nan")
    ev = ev.copy()
    ev["v"] = ev[["professional_posture", "professional_performance"]].mean(axis=1, skipna=True)
    ev = ev[ev["v"].notna() & (ev["students_count"] > 0)]
    t = ev["year"] + (ev["period"] - 1) / 2.0
    age = t.max() - t
    ev["w"] = ev["students_count"] * np.power(0.5, age / TEACHING_HALF_LIFE_YEARS)
    ev["wv"] = ev["w"] * ev["v"]
    mu = ev["wv"].sum() / ev["w"].sum()
    g = ev.groupby("teacher_id")[["w", "wv"]].sum()
    score = (g["wv"] + TEACHING_SHRINK_K * mu) / (g["w"] + TEACHING_SHRINK_K)
    return score.clip(0, 10), float(mu)


def research_points(ri: pd.DataFrame) -> pd.Series:
    """ri: teacher_id, indicator_type, quantity -> pontos totais por docente."""
    if ri.empty:
        return pd.Series(dtype=float)
    pts = ri["quantity"] * ri["indicator_type"].map(RESEARCH_WEIGHTS).fillna(0.0)
    return pts.groupby(ri["teacher_id"]).sum()


def extension_points(ei: pd.DataFrame, ref_year: int = CURRENT_YEAR) -> pd.Series:
    """ei: teacher_id, year, activity_points, product_count -> pontos com decaimento temporal."""
    if ei.empty:
        return pd.Series(dtype=float)
    decay = np.power(0.5, (ref_year - ei["year"]).clip(lower=0) / EXTENSION_HALF_LIFE_YEARS)
    pts = (ei["activity_points"] + EXTENSION_PRODUCT_POINTS * ei["product_count"]) * decay
    return pts.groupby(ei["teacher_id"]).sum()


def combine(teaching: float | None, research: float | None, extension: float | None):
    """Nota final com renormalização dos pesos das dimensões disponíveis.

    Retorna (final, is_partial) ou None se nenhuma dimensão está disponível.
    """
    parts = {"ensino": teaching, "pesquisa": research, "extensao": extension}
    avail = {k: v for k, v in parts.items() if v is not None and not pd.isna(v)}
    if not avail:
        return None
    total_w = sum(DIMENSION_WEIGHTS[k] for k in avail)
    final = sum(v * DIMENSION_WEIGHTS[k] for k, v in avail.items()) / total_w
    return float(final), len(avail) < len(DIMENSION_WEIGHTS)


def _none(x):
    return None if x is None or pd.isna(x) else float(x)


def calculate_all(db: Session) -> dict:
    teachers = pd.read_sql(db.query(Teacher.id, Teacher.name_search, Teacher.has_research_data)
                           .filter(Teacher.active.is_(True)).statement, db.bind)
    ev = pd.read_sql(db.query(TeachingEvaluation).statement, db.bind)
    ri = pd.read_sql(db.query(ResearchIndicator).statement, db.bind)
    ei = pd.read_sql(db.query(ExtensionIndicator).statement, db.bind)

    active_ids = set(teachers["id"])
    teaching_raw, mu = teaching_scores(ev[ev["teacher_id"].isin(active_ids)])
    # As médias originais (0-10) são muito concentradas (~9,2 ± 0,4); o percentil as torna comparáveis
    # às demais dimensões, que também são percentis, para que o peso de 40% tenha efeito real.
    teaching = percentile_score(teaching_raw)

    rp = research_points(ri).reindex(teachers.loc[teachers["has_research_data"], "id"]).fillna(0.0)
    research = percentile_score(rp)

    ep = extension_points(ei[ei["teacher_id"].isin(active_ids)])
    extension = percentile_score(ep)

    rows = []
    for r in teachers.itertuples():
        t, s, e = (_none(teaching.get(r.id)), _none(research.get(r.id)), _none(extension.get(r.id)))
        res = combine(t, s, e)
        if res is None:
            continue
        final, partial = res
        rows.append(dict(teacher_id=int(r.id), name=r.name_search, teaching_score=t, research_score=s,
                         extension_score=e, teaching_points=_none(teaching_raw.get(r.id)),
                         research_points=_none(rp.get(r.id)),
                         extension_points=_none(ep.get(r.id)), final_score=final,
                         rating=stars_for(final), is_partial=partial))

    rows.sort(key=lambda x: (-x["final_score"], x["name"]))
    now = datetime.now()
    for pos, row in enumerate(rows, start=1):
        row["ranking_position"] = pos
        row["calculated_at"] = now
        del row["name"]

    db.query(TeacherScore).delete()
    db.bulk_insert_mappings(TeacherScore, rows)
    db.commit()
    return {"avaliados": len(rows), "ensino": int(teaching.size), "pesquisa": int(research.size),
            "extensao": int(extension.size), "media_geral_ensino": mu}
