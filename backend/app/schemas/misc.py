from datetime import datetime

from pydantic import BaseModel


class DepartmentStat(BaseModel):
    department: str
    teachers: int
    evaluated: int
    average_score: float | None


class Bin(BaseModel):
    label: str
    start: float
    end: float
    count: int


class Overview(BaseModel):
    total_teachers: int
    evaluated_teachers: int
    partial_teachers: int
    average_score: float | None
    star_distribution: dict[str, int]
    dimension_averages: dict[str, float | None]
    dimension_coverage: dict[str, int]
    score_distribution: list[Bin]
    departments: list[DepartmentStat]
    last_calculated_at: datetime | None


class SourceOut(BaseModel):
    key: str
    name: str
    source_url: str
    dataset_updated_at: str | None
    last_imported_at: datetime | None
    records_imported: int
    records_rejected: int
    status: str
    notes: str | None


class Health(BaseModel):
    status: str
    database: bool
    teachers: int
    ranked: int
