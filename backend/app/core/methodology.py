"""Parâmetros da metodologia. Fonte única usada pelo cálculo, pela API e pela documentação."""

DIMENSION_WEIGHTS = {"ensino": 0.40, "pesquisa": 0.40, "extensao": 0.20}
DIMENSION_LABELS = {"ensino": "Ensino", "pesquisa": "Pesquisa", "extensao": "Extensão"}

# Estrelas: (nota mínima, estrelas), avaliadas em ordem decrescente sobre a nota não arredondada.
STAR_THRESHOLDS = [(9.0, 5), (8.0, 4), (7.0, 3), (5.0, 2), (0.0, 1)]

# --- Ensino ---
TEACHING_HALF_LIFE_YEARS = 3.0   # a cada 3 anos o peso de uma avaliação cai pela metade
TEACHING_SHRINK_K = 15.0         # "alunos virtuais" com a média geral (evita notas extremas com poucos alunos)

# --- Extensão ---
EXTENSION_HALF_LIFE_YEARS = 5.0
EXTENSION_PRODUCT_POINTS = 0.5
EXTENSION_ELIGIBLE_STATUS = {
    "CONCLUÍDA", "EM EXECUÇÃO", "PENDENTE DE RELATÓRIO",
    "APROVADO COM RECURSOS", "APROVADO SEM RECURSOS",
}
EXTENSION_TYPE_WEIGHTS = {
    "PROGRAMA": 1.5, "PROJETO": 1.0, "CURSO": 1.0, "PRODUTO": 1.0,
    "EVENTO": 0.5, "PRESTAÇÃO DE SERVIÇOS": 0.5,
}

# --- Pesquisa: pontos por unidade de cada indicador (colunas reais do CSV do Lattes) ---
RESEARCH_WEIGHTS = {
    # Artigos em periódicos por estrato Qualis
    "revista_a1": 10.0, "revista_a2": 8.0, "revista_b1": 6.0, "revista_b2": 4.0,
    "revista_b3": 3.0, "revista_b4": 2.0, "revista_b5": 1.0, "revista_c": 0.5,
    "revista_sem_qualis": 1.0,
    # Trabalhos em eventos
    "publicacao_em_evento_trabalho_completo": 1.5,
    "publicacao_em_evento_trabalho_resumo_expandido": 0.7,
    "publicacao_em_evento_trabalho_resumo": 0.3,
    # Livros
    "livro_publicado": 8.0, "livro_organizado_ou_editado": 4.0,
    "capitulo_de_livro_publicado": 3.0, "traducao_de_livro": 2.0,
    # Bancas
    "participacao_banca_graduacao": 0.3, "participacao_banca_especializacao": 0.4,
    "participacao_banca_mestrado": 0.8, "participacao_banca_doutorado": 1.2,
    "participacao_banca_qualificacao_mestrado": 0.5,
    "participacao_banca_qualificacao_doutorado": 0.8,
    # Orientações
    "orientacoes_tcc_graduacao": 1.0, "orientacoes_ic_concluidas": 1.5,
    "orientacoes_ic_andamento": 0.5,
    # Produção artística e tecnológica
    "partitura_musical": 2.0, "producao_artistica_cultural": 2.0,
    "patente_concedida": 10.0, "pedido_exame_patente": 3.0,
    "programa_computador_registrado": 4.0, "cultivar_protegida": 8.0,
    "desenho_industrial_registrado": 4.0, "marca_registrada": 2.0,
    "topografia_de_circuito_integrado_registrada": 4.0,
    "produto_tecnologico": 3.0, "processos_ou_tecnicas": 3.0,
}

RESEARCH_LABELS = {
    "revista_a1": "Artigos Qualis A1", "revista_a2": "Artigos Qualis A2",
    "revista_b1": "Artigos Qualis B1", "revista_b2": "Artigos Qualis B2",
    "revista_b3": "Artigos Qualis B3", "revista_b4": "Artigos Qualis B4",
    "revista_b5": "Artigos Qualis B5", "revista_c": "Artigos Qualis C",
    "revista_sem_qualis": "Artigos sem Qualis",
    "publicacao_em_evento_trabalho_completo": "Trabalhos completos em eventos",
    "publicacao_em_evento_trabalho_resumo_expandido": "Resumos expandidos em eventos",
    "publicacao_em_evento_trabalho_resumo": "Resumos em eventos",
    "livro_publicado": "Livros publicados", "livro_organizado_ou_editado": "Livros organizados/editados",
    "capitulo_de_livro_publicado": "Capítulos de livro", "traducao_de_livro": "Traduções de livro",
    "participacao_banca_graduacao": "Bancas de graduação",
    "participacao_banca_especializacao": "Bancas de especialização",
    "participacao_banca_mestrado": "Bancas de mestrado",
    "participacao_banca_doutorado": "Bancas de doutorado",
    "participacao_banca_qualificacao_mestrado": "Qualificações de mestrado",
    "participacao_banca_qualificacao_doutorado": "Qualificações de doutorado",
    "orientacoes_tcc_graduacao": "Orientações de TCC", "orientacoes_ic_concluidas": "Orientações de IC concluídas",
    "orientacoes_ic_andamento": "Orientações de IC em andamento",
    "partitura_musical": "Partituras musicais", "producao_artistica_cultural": "Produções artístico-culturais",
    "patente_concedida": "Patentes concedidas", "pedido_exame_patente": "Pedidos de exame de patente",
    "programa_computador_registrado": "Programas de computador", "cultivar_protegida": "Cultivares protegidas",
    "desenho_industrial_registrado": "Desenhos industriais", "marca_registrada": "Marcas registradas",
    "topografia_de_circuito_integrado_registrada": "Topografias de circuito integrado",
    "produto_tecnologico": "Produtos tecnológicos", "processos_ou_tecnicas": "Processos ou técnicas",
}

# Colunas do CSV de pesquisa que NÃO são indicadores quantitativos.
RESEARCH_NON_INDICATOR_COLUMNS = {"docente", "siape", "codigo_da_area_do_conhecimento", "ano"}


def stars_for(score: float) -> int:
    for minimum, stars in STAR_THRESHOLDS:
        if score >= minimum:
            return stars
    return 1
