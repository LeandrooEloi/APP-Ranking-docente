"""Normalização de textos e nomes."""
import re
import unicodedata

_PARTICLES = {"da", "de", "do", "das", "dos", "e", "di", "du"}


def normalize_name(value) -> str:
    """Chave de comparação: sem acentos, maiúscula, espaços colapsados."""
    if value is None:
        return ""
    s = unicodedata.normalize("NFKD", str(value)).encode("ascii", "ignore").decode()
    return re.sub(r"\s+", " ", s).strip().upper()


def clean_text(value) -> str | None:
    if value is None:
        return None
    s = re.sub(r"\s+", " ", str(value)).strip()
    return s or None


def display_name(value) -> str:
    """Nome em formato de exibição ('MARIA DA SILVA' -> 'Maria da Silva')."""
    s = clean_text(value) or ""
    words = []
    for i, w in enumerate(s.lower().split(" ")):
        words.append(w if (i > 0 and w in _PARTICLES) else w.capitalize())
    return " ".join(words)
