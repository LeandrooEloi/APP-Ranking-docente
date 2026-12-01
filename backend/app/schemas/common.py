from datetime import datetime
from typing import Generic, TypeVar

from pydantic import BaseModel, ConfigDict

T = TypeVar("T")


class Meta(BaseModel):
    page: int
    limit: int
    total: int
    pages: int


class Envelope(BaseModel, Generic[T]):
    """Resposta padrão: {"data": ..., "meta": ...}. Erros: {"error": {"code", "message", "details"}}."""
    data: T
    meta: Meta | None = None


class ErrorBody(BaseModel):
    code: str
    message: str
    details: list | None = None


class ErrorResponse(BaseModel):
    error: ErrorBody


class ORM(BaseModel):
    model_config = ConfigDict(from_attributes=True)


def paginate_meta(page: int, limit: int, total: int) -> Meta:
    return Meta(page=page, limit=limit, total=total, pages=max(1, -(-total // limit)))


__all__ = ["Envelope", "Meta", "ErrorResponse", "ErrorBody", "ORM", "paginate_meta", "datetime"]
