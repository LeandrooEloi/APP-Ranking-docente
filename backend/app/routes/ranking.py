from typing import Annotated, Literal

from fastapi import APIRouter, Depends, Query
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.database import get_db
from app.models import Teacher
from app.schemas.common import Envelope, ErrorResponse, paginate_meta
from app.schemas.teacher import DepartmentItem, RankingItem
from app.services.queries import ranking_page

router = APIRouter(tags=["Ranking"])

Dimension = Literal["geral", "ensino", "pesquisa", "extensao"]


@router.get("/ranking", response_model=Envelope[list[RankingItem]], responses={422: {"model": ErrorResponse}},
            summary="Ranking de docentes")
def get_ranking(
    db: Annotated[Session, Depends(get_db)],
    search: Annotated[str | None, Query(description="Busca por nome (sem distinguir acentos)")] = None,
    department: Annotated[str | None, Query(description="Unidade de lotação (nome exato)")] = None,
    dimension: Annotated[Dimension, Query(description="geral | ensino | pesquisa | extensao")] = "geral",
    order: Annotated[Literal["desc", "asc"], Query(description="desc = maiores notas primeiro")] = "desc",
    page: Annotated[int, Query(ge=1)] = 1,
    limit: Annotated[int, Query(ge=1, le=100)] = 20,
):
    """A posição (`position`) é sempre a global na dimensão escolhida, mesmo quando há filtros."""
    items, total = ranking_page(db, dimension, search, department, page, limit, order)
    return Envelope(data=items, meta=paginate_meta(page, limit, total))


@router.get("/departments", response_model=Envelope[list[DepartmentItem]], summary="Unidades de lotação")
def list_departments(db: Annotated[Session, Depends(get_db)]):
    rows = db.execute(select(Teacher.department, func.count()).where(Teacher.active.is_(True),
                      Teacher.department.is_not(None)).group_by(Teacher.department)
                      .order_by(Teacher.department)).all()
    return Envelope(data=[DepartmentItem(name=n, teachers=c) for n, c in rows])
