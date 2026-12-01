"""Importador de EXTENSÃO (atividades + produtos).

As atividades só identificam o COORDENADOR, por nome (não há SIAPE). O vínculo é feito pelo nome
normalizado, apenas para nomes únicos no cadastro. Participantes que não coordenam não aparecem.
Produtos são ligados às atividades por `id_atividade` (chave oficial).
"""
import numpy as np
import pandas as pd
from sqlalchemy.orm import Session

from app.core.config import CURRENT_YEAR
from app.core.methodology import EXTENSION_ELIGIBLE_STATUS, EXTENSION_TYPE_WEIGHTS
from app.models import ExtensionIndicator, Teacher
from app.services.fetch import fetch_source, read_csv
from app.services.importers.common import fail, name_index, start_report, to_number
from app.services.reports import save_report
from app.services.textutils import normalize_name


def run(db: Session, manual_files=None, offline=False, manual_products=None):
    fa = fetch_source("extensao_atividades", manual_files, offline)
    fp = fetch_source("extensao_produtos", manual_products, offline)
    rep = start_report("extensao_atividades", fa)
    rep_p = start_report("extensao_produtos", fp)
    if not fa.paths:
        return fail(db, rep, "Fonte ATIVIDADES DE EXTENSÃO indisponível. Informe um CSV manualmente (--file).")
    if db.query(Teacher).count() == 0:
        return fail(db, rep, "Importe DOCENTES antes de extensão.")

    act = read_csv(fa.paths[0])
    rep.read = len(act)
    need = ["id_atividade", "tipo_atividade", "ano_projeto", "coordenador", "situacao"]
    absent = [c for c in need if c not in act.columns]
    if absent:
        return fail(db, rep, f"Colunas obrigatórias ausentes: {absent}")
    rep.track_missing(act, need)

    act["ano_projeto"] = to_number(act["ano_projeto"])
    dup = act.duplicated("id_atividade", keep="first")
    rep.reject("linha repetida da mesma atividade (uma linha por local de realização)", int(dup.sum()))
    act = act[~dup]
    bad = act["id_atividade"].isna() | act["ano_projeto"].isna() | act["coordenador"].isna()
    rep.reject("id, ano ou coordenador ausente", int(bad.sum()))
    act = act[~bad]
    future = act["ano_projeto"] > CURRENT_YEAR
    rep.reject("ano do projeto no futuro", int(future.sum()))
    act = act[~future]
    ineligible = ~act["situacao"].isin(EXTENSION_ELIGIBLE_STATUS)
    rep.reject("situação não considerada (cancelada, removida, não aprovada...)", int(ineligible.sum()))
    act = act[~ineligible].copy()

    idx, ambiguous = name_index(db)
    act["nn"] = act["coordenador"].map(normalize_name)
    amb = act["nn"].isin(ambiguous)
    rep.reject("coordenador com nome ambíguo (homônimos)", int(amb.sum()))
    act["teacher_id"] = act["nn"].map(idx)
    nomatch = act["teacher_id"].isna() & ~amb
    rep.reject("coordenador não consta no cadastro de docentes (técnico, ex-docente, externo)", int(nomatch.sum()))
    act = act[act["teacher_id"].notna()].copy()
    act["teacher_id"] = act["teacher_id"].astype(int)

    # Produtos
    prod_counts = pd.Series(dtype=int)
    if fp.paths:
        prod = read_csv(fp.paths[0])
        rep_p.read = len(prod)
        if "id_atividade" in prod.columns:
            rep_p.track_missing(prod, ["id_atividade", "tipo_produto"])
            valid = prod["id_atividade"].isin(act["id_atividade"])
            rep_p.reject("produto sem atividade elegível/vinculada a docente", int((~valid).sum()))
            prod = prod[valid]
            prod_counts = prod.groupby("id_atividade").size()
            rep_p.imported = len(prod)
        else:
            rep_p.status = "parcial"
            rep_p.warnings.append("Coluna id_atividade ausente em produtos.")
    else:
        rep_p.status = "erro"
        rep_p.warnings.append("Fonte PRODUTOS DE EXTENSÃO indisponível; extensão calculada só com atividades.")

    act["products"] = act["id_atividade"].map(prod_counts).fillna(0).astype(int)
    act["type_weight"] = act["tipo_atividade"].map(EXTENSION_TYPE_WEIGHTS)
    unknown_types = sorted(set(act.loc[act["type_weight"].isna(), "tipo_atividade"].dropna()))
    if unknown_types:
        rep.warnings.append(f"Tipos de atividade sem peso (peso 1.0 assumido): {unknown_types}")
    act["type_weight"] = act["type_weight"].fillna(1.0)

    g = act.groupby(["teacher_id", "ano_projeto"]).agg(
        activity_count=("id_atividade", "size"), activity_points=("type_weight", "sum"),
        product_count=("products", "sum")).reset_index()
    rows = [dict(teacher_id=int(r.teacher_id), year=int(r.ano_projeto), activity_count=int(r.activity_count),
                 activity_points=float(r.activity_points), product_count=int(r.product_count))
            for r in g.itertuples()]
    db.query(ExtensionIndicator).delete()
    db.bulk_insert_mappings(ExtensionIndicator, rows)
    db.commit()

    rep.imported = len(act)
    rep.notes.append(f"{int(act['teacher_id'].nunique())} docentes com ao menos uma atividade coordenada.")
    save_report(db, rep)
    save_report(db, rep_p)
    return rep
