from typing import Annotated

from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.core.errors import NotFound
from app.database import get_db
from app.models import Teacher
from app.schemas.common import Envelope, ErrorResponse, paginate_meta
from app.schemas.teacher import TeacherListItem, TeacherProfile, TeacherScores
from app.services.queries import score_summary, teacher_scores_detail, teachers_page

router = APIRouter(prefix="/teachers", tags=["Docentes"])


def _get_or_404(db: Session, teacher_id: int) -> Teacher:
    t = db.get(Teacher, teacher_id)
    if t is None or not t.active:
        raise NotFound(f"Docente {teacher_id} não encontrado.")
    return t


@router.get("", response_model=Envelope[list[TeacherListItem]], summary="Lista e pesquisa docentes")
def list_teachers(
    db: Annotated[Session, Depends(get_db)],
    search: str | None = None,
    department: str | None = None,
    page: Annotated[int, Query(ge=1)] = 1,
    limit: Annotated[int, Query(ge=1, le=100)] = 20,
):
    items, total = teachers_page(db, search, department, page, limit)
    return Envelope(data=items, meta=paginate_meta(page, limit, total))


@router.get("/{teacher_id}", response_model=Envelope[TeacherProfile], responses={404: {"model": ErrorResponse}},
            summary="Perfil do docente")
def get_teacher(teacher_id: int, db: Annotated[Session, Depends(get_db)]):
    t = _get_or_404(db, teacher_id)
    return Envelope(data=dict(id=t.id, name=t.name, formation=t.formation, department=t.department,
                              category=t.category, functional_class=t.functional_class, bond=t.bond,
                              workload=t.workload, active=t.active, score=score_summary(db, t.score)))


@router.get("/{teacher_id}/scores", response_model=Envelope[TeacherScores],
            responses={404: {"model": ErrorResponse}}, summary="Notas e indicadores individuais")
def get_teacher_scores(teacher_id: int, db: Annotated[Session, Depends(get_db)]):
    t = _get_or_404(db, teacher_id)
    return Envelope(data=teacher_scores_detail(db, t))
