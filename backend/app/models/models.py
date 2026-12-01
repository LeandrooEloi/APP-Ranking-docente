from datetime import datetime

from sqlalchemy import (
    Boolean, CheckConstraint, DateTime, Float, ForeignKey, Index, Integer, String, UniqueConstraint,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database.session import Base


class Teacher(Base):
    __tablename__ = "teachers"

    id: Mapped[int] = mapped_column(primary_key=True)
    external_id: Mapped[str] = mapped_column(String(20), unique=True, nullable=False)  # SIAPE: uso interno
    name: Mapped[str] = mapped_column(String(200), nullable=False)
    name_search: Mapped[str] = mapped_column(String(200), nullable=False, index=True)  # sem acentos, maiúsculo
    formation: Mapped[str | None] = mapped_column(String(60))
    department: Mapped[str | None] = mapped_column(String(200), index=True)
    department_id: Mapped[str | None] = mapped_column(String(20))
    category: Mapped[str | None] = mapped_column(String(120))
    functional_class: Mapped[str | None] = mapped_column(String(60))
    bond: Mapped[str | None] = mapped_column(String(60))
    workload: Mapped[str | None] = mapped_column(String(60))
    active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    has_research_data: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)

    evaluations = relationship("TeachingEvaluation", back_populates="teacher", cascade="all, delete-orphan")
    research = relationship("ResearchIndicator", back_populates="teacher", cascade="all, delete-orphan")
    extension = relationship("ExtensionIndicator", back_populates="teacher", cascade="all, delete-orphan")
    score = relationship("TeacherScore", back_populates="teacher", uselist=False, cascade="all, delete-orphan")


class TeachingEvaluation(Base):
    """Avaliações agregadas por docente/ano/período (média ponderada pelo nº de discentes)."""
    __tablename__ = "teaching_evaluations"
    __table_args__ = (
        UniqueConstraint("teacher_id", "year", "period", name="uq_eval_teacher_period"),
        CheckConstraint("students_count > 0", name="ck_eval_students_positive"),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    teacher_id: Mapped[int] = mapped_column(ForeignKey("teachers.id", ondelete="CASCADE"), index=True)
    year: Mapped[int] = mapped_column(Integer, nullable=False)
    period: Mapped[int] = mapped_column(Integer, nullable=False)
    classes_count: Mapped[int] = mapped_column(Integer, nullable=False)
    students_count: Mapped[int] = mapped_column(Integer, nullable=False)
    professional_posture: Mapped[float | None] = mapped_column(Float)
    professional_performance: Mapped[float | None] = mapped_column(Float)
    student_self_evaluation: Mapped[float | None] = mapped_column(Float)

    teacher = relationship("Teacher", back_populates="evaluations")


class ResearchIndicator(Base):
    """Formato longo: apenas quantidades > 0. A cobertura é registrada em Teacher.has_research_data."""
    __tablename__ = "research_indicators"
    __table_args__ = (
        UniqueConstraint("teacher_id", "year", "indicator_type", name="uq_research_teacher_year_type"),
        CheckConstraint("quantity > 0", name="ck_research_quantity_positive"),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    teacher_id: Mapped[int] = mapped_column(ForeignKey("teachers.id", ondelete="CASCADE"), index=True)
    year: Mapped[int] = mapped_column(Integer, nullable=False)
    indicator_type: Mapped[str] = mapped_column(String(80), nullable=False)
    quantity: Mapped[int] = mapped_column(Integer, nullable=False)

    teacher = relationship("Teacher", back_populates="research")


class ExtensionIndicator(Base):
    __tablename__ = "extension_indicators"
    __table_args__ = (UniqueConstraint("teacher_id", "year", name="uq_extension_teacher_year"),)

    id: Mapped[int] = mapped_column(primary_key=True)
    teacher_id: Mapped[int] = mapped_column(ForeignKey("teachers.id", ondelete="CASCADE"), index=True)
    year: Mapped[int] = mapped_column(Integer, nullable=False)
    activity_count: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    activity_points: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)
    product_count: Mapped[int] = mapped_column(Integer, nullable=False, default=0)

    teacher = relationship("Teacher", back_populates="extension")


class TeacherScore(Base):
    __tablename__ = "teacher_scores"
    __table_args__ = (
        CheckConstraint("rating BETWEEN 1 AND 5", name="ck_score_rating"),
        Index("ix_score_final", "final_score"),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    teacher_id: Mapped[int] = mapped_column(ForeignKey("teachers.id", ondelete="CASCADE"), unique=True)
    teaching_score: Mapped[float | None] = mapped_column(Float)
    research_score: Mapped[float | None] = mapped_column(Float)
    extension_score: Mapped[float | None] = mapped_column(Float)
    teaching_points: Mapped[float | None] = mapped_column(Float)  # média ponderada 0-10 (antes do percentil)
    research_points: Mapped[float | None] = mapped_column(Float)
    extension_points: Mapped[float | None] = mapped_column(Float)
    final_score: Mapped[float] = mapped_column(Float, nullable=False)
    rating: Mapped[int] = mapped_column(Integer, nullable=False)
    ranking_position: Mapped[int] = mapped_column(Integer, nullable=False, index=True)
    is_partial: Mapped[bool] = mapped_column(Boolean, nullable=False)
    calculated_at: Mapped[datetime] = mapped_column(DateTime, nullable=False)

    teacher = relationship("Teacher", back_populates="score")


class DataSource(Base):
    __tablename__ = "data_sources"

    id: Mapped[int] = mapped_column(primary_key=True)
    key: Mapped[str] = mapped_column(String(40), unique=True, nullable=False)
    name: Mapped[str] = mapped_column(String(120), nullable=False)
    source_url: Mapped[str] = mapped_column(String(500), nullable=False)
    dataset_updated_at: Mapped[str | None] = mapped_column(String(40))  # metadata_modified do CKAN
    last_imported_at: Mapped[datetime | None] = mapped_column(DateTime)
    records_imported: Mapped[int] = mapped_column(Integer, default=0)
    records_rejected: Mapped[int] = mapped_column(Integer, default=0)
    status: Mapped[str] = mapped_column(String(20), default="pendente")  # ok | parcial | erro | pendente
    notes: Mapped[str | None] = mapped_column(String(500))
