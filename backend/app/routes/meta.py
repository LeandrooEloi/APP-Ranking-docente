from typing import Annotated

from fastapi import APIRouter, Depends
from sqlalchemy import func, select, text
from sqlalchemy.orm import Session

from app.core import methodology as m
from app.database import get_db
from app.models import DataSource, Teacher, TeacherScore
from app.schemas.common import Envelope
from app.schemas.misc import Health, SourceOut

router = APIRouter(tags=["Sistema"])


@router.get("/health", response_model=Envelope[Health], summary="Verifica se a API está no ar")
def health(db: Annotated[Session, Depends(get_db)]):
    ok = True
    try:
        db.execute(text("SELECT 1"))
    except Exception:
        ok = False
    return Envelope(data=Health(
        status="ok" if ok else "degraded", database=ok,
        teachers=db.scalar(select(func.count()).select_from(Teacher)) or 0,
        ranked=db.scalar(select(func.count()).select_from(TeacherScore)) or 0))


@router.get("/sources", response_model=Envelope[list[SourceOut]], summary="Fontes de dados e atualização")
def sources(db: Annotated[Session, Depends(get_db)]):
    return Envelope(data=[SourceOut.model_validate(s, from_attributes=True)
                          for s in db.scalars(select(DataSource).order_by(DataSource.id))])


@router.get("/methodology", summary="Metodologia do ranking")
def methodology(db: Annotated[Session, Depends(get_db)]):
    last = db.scalar(select(func.max(TeacherScore.calculated_at)))
    groups = {
        "Artigos em periódicos (Qualis)": [k for k in m.RESEARCH_WEIGHTS if k.startswith("revista_")],
        "Trabalhos em eventos": [k for k in m.RESEARCH_WEIGHTS if k.startswith("publicacao_")],
        "Livros e capítulos": ["livro_publicado", "livro_organizado_ou_editado", "capitulo_de_livro_publicado",
                               "traducao_de_livro"],
        "Bancas": [k for k in m.RESEARCH_WEIGHTS if k.startswith("participacao_banca")],
        "Orientações": [k for k in m.RESEARCH_WEIGHTS if k.startswith("orientacoes_")],
        "Patentes, registros e produção técnica/artística": [
            k for k in m.RESEARCH_WEIGHTS if k in {
                "partitura_musical", "producao_artistica_cultural", "patente_concedida", "pedido_exame_patente",
                "programa_computador_registrado", "cultivar_protegida", "desenho_industrial_registrado",
                "marca_registrada", "topografia_de_circuito_integrado_registrada", "produto_tecnologico",
                "processos_ou_tecnicas"}],
    }
    return {"data": {
        "objective": "Classificar docentes da UFRN a partir de dados públicos de ensino, pesquisa e extensão, "
                     "de forma transparente e reprodutível. É um exercício acadêmico, não um ranking oficial.",
        "formula": "Nota final = Ensino × 0,40 + Pesquisa × 0,40 + Extensão × 0,20",
        "partial_rule": "Se uma dimensão não estiver disponível para o docente, os pesos das demais são "
                        "renormalizados (ex.: Ensino 9 e Pesquisa 8 → 9×0,5 + 8×0,5 = 8,5) e a nota é marcada "
                        "como parcial. Dimensão sem dados nunca recebe nota zero.",
        "dimensions": [
            {"key": "ensino", "label": "Ensino", "weight": m.DIMENSION_WEIGHTS["ensino"],
             "description": "Média de postura profissional e atuação profissional das avaliações discentes "
                            "(escala 0-10), ponderada pelo nº de discentes e com meia-vida de "
                            f"{m.TEACHING_HALF_LIFE_YEARS:g} anos para dar mais peso aos semestres recentes. "
                            f"Aplica-se encolhimento em direção à média geral ({m.TEACHING_SHRINK_K:g} discentes "
                            "virtuais) para não privilegiar docentes com poucos alunos. A média resultante é "
                            "convertida em percentil (0-10) entre os docentes avaliados.",
             "source": "Avaliação de Docência"},
            {"key": "pesquisa", "label": "Pesquisa", "weight": m.DIMENSION_WEIGHTS["pesquisa"],
             "description": "Soma de pontos de produção acadêmica (Lattes) de 2011 a 2020: cada indicador "
                            "tem um peso por unidade, refletindo relevância. O total é convertido em percentil "
                            "(0-10) entre os docentes com registro de pesquisa.",
             "source": "Indicadores de Pesquisa"},
            {"key": "extensao", "label": "Extensão", "weight": m.DIMENSION_WEIGHTS["extensao"],
             "description": "Atividades de extensão coordenadas (ponderadas por tipo, com meia-vida de "
                            f"{m.EXTENSION_HALF_LIFE_YEARS:g} anos) mais produtos gerados "
                            f"({m.EXTENSION_PRODUCT_POINTS:g} ponto cada), convertidos em percentil (0-10). "
                            "Só há nota para docentes que coordenaram ao menos uma atividade; para os demais a "
                            "dimensão é marcada como indisponível.",
             "source": "Atividades e Produtos de Extensão"},
        ],
        "stars": [{"min": lo, "stars": s} for lo, s in m.STAR_THRESHOLDS],
        "research_indicators": [
            {"group": g, "items": [{"key": k, "label": m.RESEARCH_LABELS[k], "points": m.RESEARCH_WEIGHTS[k]}
                                   for k in keys]} for g, keys in groups.items()],
        "extension_types": [{"type": k, "points": v} for k, v in m.EXTENSION_TYPE_WEIGHTS.items()],
        "sources": [
            {"name": "Docentes", "url": "https://dados.ufrn.br/dataset/docentes"},
            {"name": "Avaliação de Docência", "url": "https://dados.ufrn.br/dataset/avaliacoes-de-docencia"},
            {"name": "Indicadores de Pesquisa", "url": "https://dados.ufrn.br/dataset/indicadores-de-pesquisa"},
            {"name": "Atividades de Extensão", "url": "https://dados.ufrn.br/dataset/atividades-de-extensao"},
            {"name": "Produtos de Extensão", "url": "https://dados.ufrn.br/dataset/produtos-de-extensao"},
        ],
        "limitations": [
            "Ensino e Extensão não têm SIAPE: o vínculo com o docente é feito pelo nome (apenas nomes únicos); "
            "homônimos são descartados.",
            "Extensão considera apenas o coordenador da atividade; docentes que apenas participam ficam sem nota.",
            "Os indicadores de pesquisa cobrem 2011-2020 e dependem do preenchimento do currículo Lattes.",
            "Notas por percentil medem posição relativa entre os docentes avaliados, não qualidade absoluta.",
            "A avaliação discente reflete percepção das turmas e pode sofrer vieses (disciplina, carga, porte).",
            "Os pesos dos indicadores de pesquisa e extensão são uma escolha metodológica deste projeto.",
        ],
        "last_calculated_at": last.isoformat() if last else None,
    }}
