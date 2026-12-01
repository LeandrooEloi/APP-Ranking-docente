"""Coleta: resolve os URLs reais dos CSVs via API CKAN e baixa os arquivos."""
import logging
from dataclasses import dataclass, field
from pathlib import Path

import pandas as pd
import requests

from app.core.config import CKAN_API, DATA_RAW, HTTP_TIMEOUT, SOURCES

log = logging.getLogger("fetch")


@dataclass
class FetchResult:
    paths: list[Path] = field(default_factory=list)
    source_url: str = ""
    dataset_updated_at: str | None = None
    warnings: list[str] = field(default_factory=list)


def read_csv(path: Path) -> pd.DataFrame:
    """Lê CSV do portal (separador ';', textos entre aspas, 'null' como ausente)."""
    for enc in ("utf-8-sig", "latin-1"):
        try:
            return pd.read_csv(path, sep=";", dtype=str, encoding=enc, na_values=["null", "NULL", ""],
                               keep_default_na=False)
        except UnicodeDecodeError:
            continue
    raise ValueError(f"Não foi possível decodificar {path}")


try:  # usa o repositório de certificados do sistema operacional, se disponível
    import truststore
    truststore.inject_into_ssl()
except Exception:  # pragma: no cover
    pass


def _get(url: str, **kwargs):
    """GET com verificação TLS sempre ativa.

    O servidor do portal não envia a cadeia intermediária de certificados; com `truststore` o Python usa o
    repositório do sistema operacional (que a completa). Sem ele, a coleta online falha com erro de
    certificado e o importador cai no fallback (cópia local em data/raw ou CSV manual via --file).
    """
    return requests.get(url, timeout=HTTP_TIMEOUT, **kwargs)


def _ckan_package(slug: str) -> dict:
    r = _get(CKAN_API, params={"id": slug})
    r.raise_for_status()
    payload = r.json()
    if not payload.get("success"):
        raise RuntimeError(f"CKAN retornou erro para {slug}")
    return payload["result"]


def _download(url: str, dest: Path) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    with _get(url, stream=True) as r:
        r.raise_for_status()
        tmp = dest.with_suffix(dest.suffix + ".part")
        with open(tmp, "wb") as f:
            for chunk in r.iter_content(1 << 20):
                f.write(chunk)
        tmp.replace(dest)


def fetch_source(key: str, manual_files: list[str] | None = None, offline: bool = False) -> FetchResult:
    """Obtém os CSVs de uma fonte. Ordem: arquivo manual > download CKAN > cópia local em data/raw.

    Nunca lança exceção por falha de rede: registra aviso e tenta usar arquivos já baixados.
    """
    src = SOURCES[key]
    res = FetchResult(source_url=src["portal"])

    if manual_files:
        res.paths = [Path(p) for p in manual_files]
        res.warnings.append("Importação manual de arquivo CSV informado pelo usuário.")
        return res

    if not offline:
        try:
            pkg = _ckan_package(src["slug"])
            res.dataset_updated_at = pkg.get("metadata_modified")
            csvs = [r for r in pkg["resources"] if (r.get("format") or "").upper() == "CSV"]
            for r in csvs:
                dest = DATA_RAW / Path(r["url"]).name
                log.info("Baixando %s", r["url"])
                _download(r["url"], dest)
                res.paths.append(dest)
            if res.paths:
                return res
            res.warnings.append("Nenhum recurso CSV encontrado nos metadados do CKAN.")
        except Exception as exc:  # rede, HTTP, JSON...
            res.warnings.append(f"Falha ao baixar do portal ({exc}).")
            log.warning("Falha em %s: %s", key, exc)

    # Fallback: arquivos já presentes em data/raw
    local = LOCAL_PATTERNS.get(key, [])
    for pattern in local:
        res.paths += sorted(DATA_RAW.glob(pattern))
    if res.paths:
        res.warnings.append("Usando cópia local de data/raw (portal indisponível ou modo offline).")
    return res


LOCAL_PATTERNS = {
    "docentes": ["docentes.csv"],
    "avaliacoes": ["avaliacaodocencia.csv"],
    "pesquisa": ["indicadores-pesquisa-*.csv"],
    "extensao_atividades": ["atividades-extensao.csv"],
    "extensao_produtos": ["produtos-extensao.csv"],
}
