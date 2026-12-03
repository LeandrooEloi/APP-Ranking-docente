from datetime import datetime

from pydantic import BaseModel


class RankingItem(BaseModel):
    position: int                       # posição na dimensão solicitada (global, independe de filtros)
    id: int
    name: str
    department: str | None
    dimension: str                      # geral | ensino | pesquisa | extensao
    score: float                        # nota da dimensão solicitada
    final_score: float
    rating: int
    is_partial: bool
    teaching_score: float | None
    research_score: float | None
    extension_score: float | None
    dimensions_used: list[str]


class TeacherListItem(BaseModel):
    id: int
    name: str
    department: str | None
    formation: str | None
    category: str | None
    final_score: float | None
    rating: int | None
    ranking_position: int | None
    is_partial: bool | None


class PeerComparison(BaseModel):
    department: str | None
    department_position: int | None
    department_total: int
    percentile_top: float
    department_avg_final: float | None
    department_avg_teaching: float | None
    department_avg_research: float | None
    department_avg_extension: float | None
    ufrn_avg_final: float | None
    ufrn_avg_teaching: float | None
    ufrn_avg_research: float | None
    ufrn_avg_extension: float | None


class ScoreSummary(BaseModel):
    teaching_score: float | None
    research_score: float | None
    extension_score: float | None
    final_score: float
    rating: int
    ranking_position: int
    total_ranked: int
    is_partial: bool
    dimensions_used: list[str]
    dimensions_missing: list[str]
    calculated_at: datetime
    peer_comparison: PeerComparison | None = None


class TeacherProfile(BaseModel):
    id: int
    name: str
    formation: str | None
    department: str | None
    category: str | None
    functional_class: str | None
    bond: str | None
    workload: str | None
    active: bool
    score: ScoreSummary | None


class DimensionDetail(BaseModel):
    key: str
    label: str
    weight: float
    effective_weight: float | None      # peso após renormalização (None se indisponível)
    available: bool
    score: float | None
    position: int | None                # posição nesta dimensão
    total_ranked: int
    reason_unavailable: str | None


class TeachingHistoryItem(BaseModel):
    year: int
    period: int
    classes_count: int
    students_count: int
    professional_posture: float | None
    professional_performance: float | None
    student_self_evaluation: float | None


class TeachingDetail(BaseModel):
    available: bool
    weighted_average: float | None      # média ponderada recente, 0-10 (já com encolhimento)
    total_students: int
    history: list[TeachingHistoryItem]


class ResearchTypeItem(BaseModel):
    indicator_type: str
    label: str
    quantity: int
    weight: float
    points: float


class ResearchYearItem(BaseModel):
    year: int
    points: float


class ResearchDetail(BaseModel):
    available: bool
    total_points: float | None
    by_type: list[ResearchTypeItem]
    by_year: list[ResearchYearItem]


class ExtensionYearItem(BaseModel):
    year: int
    activity_count: int
    product_count: int


class ExtensionDetail(BaseModel):
    available: bool
    total_activities: int
    total_products: int
    points: float | None
    by_year: list[ExtensionYearItem]


class TeacherScores(BaseModel):
    teacher_id: int
    name: str
    summary: ScoreSummary | None
    dimensions: list[DimensionDetail]
    teaching: TeachingDetail
    research: ResearchDetail
    extension: ExtensionDetail


class DepartmentItem(BaseModel):
    name: str
    teachers: int
