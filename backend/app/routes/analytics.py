from typing import Annotated

from fastapi import APIRouter, Depends
from sqlalchemy import case, func, select
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import Teacher, TeacherScore
from app.schemas.common import Envelope
from app.schemas.misc import Bin, DepartmentStat, Overview

router = APIRouter(prefix="/analytics", tags=["Análises"])


def _avg(db, col):
    v = db.scalar(select(func.avg(col)))
    return round(float(v), 4) if v is not None else None


@router.get("/overview", response_model=Envelope[Overview], summary="Visão geral e estatísticas")
def overview(db: Annotated[Session, Depends(get_db)]):
    total = db.scalar(select(func.count()).select_from(Teacher).where(Teacher.active.is_(True))) or 0
    S = TeacherScore
    evaluated = db.scalar(select(func.count()).select_from(S)) or 0
    partial = db.scalar(select(func.count()).select_from(S).where(S.is_partial.is_(True))) or 0

    stars = {str(i): 0 for i in range(1, 6)}
    for rating, n in db.execute(select(S.rating, func.count()).group_by(S.rating)):
        stars[str(rating)] = n

    scores = [r[0] for r in db.execute(select(S.final_score))]
    bins = []
    for i in range(10):
        lo, hi = float(i), float(i + 1)
        n = sum(1 for v in scores if lo <= v < hi or (i == 9 and v == 10.0))
        bins.append(Bin(label=f"{i}-{i + 1}", start=lo, end=hi, count=n))

    dept_rows = db.execute(
        select(Teacher.department, func.count(Teacher.id), func.count(S.id), func.avg(S.final_score))
        .outerjoin(S, S.teacher_id == Teacher.id)
        .where(Teacher.active.is_(True), Teacher.department.is_not(None))
        .group_by(Teacher.department).order_by(func.count(Teacher.id).desc())).all()
    departments = [DepartmentStat(department=d, teachers=t, evaluated=e,
                                  average_score=round(float(a), 3) if a is not None else None)
                   for d, t, e, a in dept_rows]

    return Envelope(data=Overview(
        total_teachers=total, evaluated_teachers=evaluated, partial_teachers=partial,
        average_score=_avg(db, S.final_score), star_distribution=stars,
        dimension_averages={"ensino": _avg(db, S.teaching_score), "pesquisa": _avg(db, S.research_score),
                            "extensao": _avg(db, S.extension_score)},
        dimension_coverage={
            "ensino": db.scalar(select(func.count(S.teaching_score))) or 0,
            "pesquisa": db.scalar(select(func.count(S.research_score))) or 0,
            "extensao": db.scalar(select(func.count(S.extension_score))) or 0},
        score_distribution=bins, departments=departments,
        last_calculated_at=db.scalar(select(func.max(S.calculated_at)))))
