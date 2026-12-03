"""Consultas de leitura usadas pela API."""
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.core.methodology import DIMENSION_LABELS, DIMENSION_WEIGHTS, RESEARCH_LABELS, RESEARCH_WEIGHTS
from app.models import ExtensionIndicator, ResearchIndicator, Teacher, TeacherScore, TeachingEvaluation
from app.services.textutils import normalize_name

DIM_COLUMNS = {
    "geral": TeacherScore.final_score,
    "ensino": TeacherScore.teaching_score,
    "pesquisa": TeacherScore.research_score,
    "extensao": TeacherScore.extension_score,
}
DIM_KEYS = ("ensino", "pesquisa", "extensao")


def _scores_by_dim(s: TeacherScore) -> dict[str, float | None]:
    return {"ensino": s.teaching_score, "pesquisa": s.research_score, "extensao": s.extension_score}


def dimensions_used(s: TeacherScore) -> list[str]:
    return [k for k, v in _scores_by_dim(s).items() if v is not None]


def apply_filters(stmt, search: str | None, department: str | None):
    if search and search.strip():
        stmt = stmt.where(Teacher.name_search.like(f"%{normalize_name(search)}%"))
    if department and department.strip():
        stmt = stmt.where(func.lower(Teacher.department) == department.strip().lower())
    return stmt


def ranking_page(db: Session, dimension: str, search, department, page: int, limit: int, order: str = "desc"):
    col = DIM_COLUMNS[dimension]
    pos = func.row_number().over(order_by=(col.desc(), Teacher.name_search)).label("position")
    ranked = (select(Teacher.id.label("tid"), pos)
              .join(TeacherScore, TeacherScore.teacher_id == Teacher.id)
              .where(col.is_not(None), Teacher.active.is_(True)).subquery())

    base = (select(Teacher, TeacherScore, ranked.c.position)
            .join(TeacherScore, TeacherScore.teacher_id == Teacher.id)
            .join(ranked, ranked.c.tid == Teacher.id))
    base = apply_filters(base, search, department)
    total = db.scalar(select(func.count()).select_from(base.order_by(None).subquery()))
    ordering = ranked.c.position.desc() if order == "asc" else ranked.c.position
    rows = db.execute(base.order_by(ordering).offset((page - 1) * limit).limit(limit)).all()

    items = [dict(position=int(p), id=t.id, name=t.name, department=t.department, dimension=dimension,
                  score=float(col_value(s, dimension)), final_score=s.final_score, rating=s.rating,
                  is_partial=s.is_partial, teaching_score=s.teaching_score, research_score=s.research_score,
                  extension_score=s.extension_score, dimensions_used=dimensions_used(s))
             for t, s, p in rows]
    return items, total or 0


def col_value(s: TeacherScore, dimension: str):
    return {"geral": s.final_score, "ensino": s.teaching_score, "pesquisa": s.research_score,
            "extensao": s.extension_score}[dimension]


def teachers_page(db: Session, search, department, page: int, limit: int):
    base = (select(Teacher, TeacherScore)
            .outerjoin(TeacherScore, TeacherScore.teacher_id == Teacher.id)
            .where(Teacher.active.is_(True)))
    base = apply_filters(base, search, department)
    total = db.scalar(select(func.count()).select_from(base.order_by(None).subquery()))
    rows = db.execute(base.order_by(Teacher.name_search).offset((page - 1) * limit).limit(limit)).all()
    items = [dict(id=t.id, name=t.name, department=t.department, formation=t.formation, category=t.category,
                  final_score=s.final_score if s else None, rating=s.rating if s else None,
                  ranking_position=s.ranking_position if s else None, is_partial=s.is_partial if s else None)
             for t, s in rows]
    return items, total or 0


def total_ranked(db: Session) -> int:
    return db.scalar(select(func.count()).select_from(TeacherScore)) or 0


def _round_opt(v, ndigits: int = 2) -> float | None:
    return round(float(v), ndigits) if v is not None else None


def peer_comparison(db: Session, s: TeacherScore) -> dict:
    """Calcula a posição e médias comparativas do docente frente aos pares da unidade e da UFRN."""
    tot_ufrn = total_ranked(db)
    u_row = db.execute(
        select(
            func.avg(TeacherScore.final_score),
            func.avg(TeacherScore.teaching_score),
            func.avg(TeacherScore.research_score),
            func.avg(TeacherScore.extension_score),
        )
    ).one()

    teacher = s.teacher
    dept = teacher.department if teacher is not None else None
    dept_pos = None
    dept_total = 0
    d_row = (None, None, None, None)

    if dept:
        dept_total = db.scalar(
            select(func.count())
            .select_from(TeacherScore)
            .join(Teacher, Teacher.id == TeacherScore.teacher_id)
            .where(Teacher.active.is_(True), Teacher.department == dept)
        ) or 0
        if dept_total > 0 and teacher is not None:
            above_dept = db.scalar(
                select(func.count())
                .select_from(TeacherScore)
                .join(Teacher, Teacher.id == TeacherScore.teacher_id)
                .where(
                    Teacher.active.is_(True),
                    Teacher.department == dept,
                    (TeacherScore.final_score > s.final_score)
                    | ((TeacherScore.final_score == s.final_score) & (Teacher.name_search < teacher.name_search)),
                )
            ) or 0
            dept_pos = above_dept + 1
        d_row = db.execute(
            select(
                func.avg(TeacherScore.final_score),
                func.avg(TeacherScore.teaching_score),
                func.avg(TeacherScore.research_score),
                func.avg(TeacherScore.extension_score),
            )
            .join(Teacher, Teacher.id == TeacherScore.teacher_id)
            .where(Teacher.active.is_(True), Teacher.department == dept)
        ).one()

    pct_top = round((s.ranking_position / tot_ufrn) * 100.0, 1) if tot_ufrn else 100.0
    return dict(
        department=dept,
        department_position=dept_pos,
        department_total=dept_total,
        percentile_top=pct_top,
        department_avg_final=_round_opt(d_row[0]),
        department_avg_teaching=_round_opt(d_row[1]),
        department_avg_research=_round_opt(d_row[2]),
        department_avg_extension=_round_opt(d_row[3]),
        ufrn_avg_final=_round_opt(u_row[0]),
        ufrn_avg_teaching=_round_opt(u_row[1]),
        ufrn_avg_research=_round_opt(u_row[2]),
        ufrn_avg_extension=_round_opt(u_row[3]),
    )


def score_summary(db: Session, s: TeacherScore | None):
    if s is None:
        return None
    used = dimensions_used(s)
    return dict(teaching_score=s.teaching_score, research_score=s.research_score,
                extension_score=s.extension_score, final_score=s.final_score, rating=s.rating,
                ranking_position=s.ranking_position, total_ranked=total_ranked(db), is_partial=s.is_partial,
                dimensions_used=used, dimensions_missing=[k for k in DIM_KEYS if k not in used],
                calculated_at=s.calculated_at, peer_comparison=peer_comparison(db, s))


def dimension_position(db: Session, dimension: str, value: float) -> tuple[int, int]:
    col = DIM_COLUMNS[dimension]
    above = db.scalar(select(func.count()).select_from(TeacherScore).where(col > value)) or 0
    total = db.scalar(select(func.count()).select_from(TeacherScore).where(col.is_not(None))) or 0
    return above + 1, total


_UNAVAILABLE = {
    "ensino": "Sem avaliações de docência vinculadas a este docente.",
    "pesquisa": "Sem registro nos indicadores de pesquisa (Lattes) para este docente.",
    "extensao": "Nenhuma atividade de extensão coordenada por este docente foi encontrada nas bases.",
}


def teacher_scores_detail(db: Session, t: Teacher):
    s = t.score
    summary = score_summary(db, s)
    used = dimensions_used(s) if s else []
    total_w = sum(DIMENSION_WEIGHTS[k] for k in used)
    dims = []
    for k in DIM_KEYS:
        val = _scores_by_dim(s)[k] if s else None
        pos, tot = dimension_position(db, k, val) if val is not None else (None, 0)
        if val is None:
            tot = db.scalar(select(func.count()).select_from(TeacherScore).where(DIM_COLUMNS[k].is_not(None))) or 0
        dims.append(dict(key=k, label=DIMENSION_LABELS[k], weight=DIMENSION_WEIGHTS[k],
                         effective_weight=(DIMENSION_WEIGHTS[k] / total_w) if val is not None and total_w else None,
                         available=val is not None, score=val, position=pos, total_ranked=tot,
                         reason_unavailable=None if val is not None else _UNAVAILABLE[k]))

    evs = db.scalars(select(TeachingEvaluation).where(TeachingEvaluation.teacher_id == t.id)
                     .order_by(TeachingEvaluation.year.desc(), TeachingEvaluation.period.desc())).all()
    teaching = dict(available=bool(s and s.teaching_score is not None),
                    weighted_average=s.teaching_points if s else None,
                    total_students=sum(e.students_count for e in evs),
                    history=[dict(year=e.year, period=e.period, classes_count=e.classes_count,
                                  students_count=e.students_count, professional_posture=e.professional_posture,
                                  professional_performance=e.professional_performance,
                                  student_self_evaluation=e.student_self_evaluation) for e in evs])

    rows = db.execute(select(ResearchIndicator.indicator_type, func.sum(ResearchIndicator.quantity))
                      .where(ResearchIndicator.teacher_id == t.id).group_by(ResearchIndicator.indicator_type)).all()
    by_type = []
    for typ, qty in rows:
        w = RESEARCH_WEIGHTS.get(typ, 0.0)
        by_type.append(dict(indicator_type=typ, label=RESEARCH_LABELS.get(typ, typ), quantity=int(qty),
                            weight=w, points=round(qty * w, 2)))
    by_type.sort(key=lambda x: -x["points"])
    yrows = db.execute(select(ResearchIndicator.year, ResearchIndicator.indicator_type, ResearchIndicator.quantity)
                       .where(ResearchIndicator.teacher_id == t.id)).all()
    ypts: dict[int, float] = {}
    for y, typ, q in yrows:
        ypts[y] = ypts.get(y, 0.0) + q * RESEARCH_WEIGHTS.get(typ, 0.0)
    research = dict(available=bool(s and s.research_score is not None),
                    total_points=s.research_points if s else None, by_type=by_type,
                    by_year=[dict(year=y, points=round(p, 2)) for y, p in sorted(ypts.items())])

    ext = db.scalars(select(ExtensionIndicator).where(ExtensionIndicator.teacher_id == t.id)
                     .order_by(ExtensionIndicator.year)).all()
    extension = dict(available=bool(s and s.extension_score is not None),
                     total_activities=sum(e.activity_count for e in ext),
                     total_products=sum(e.product_count for e in ext),
                     points=s.extension_points if s else None,
                     by_year=[dict(year=e.year, activity_count=e.activity_count, product_count=e.product_count)
                              for e in ext])
    return dict(teacher_id=t.id, name=t.name, summary=summary, dimensions=dims, teaching=teaching,
                research=research, extension=extension)
