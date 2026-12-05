# Ranking Docente UFRN

Plataforma mobile de análise e classificação de docentes da Universidade Federal do Rio Grande do Norte, construída **exclusivamente com dados abertos** de [dados.ufrn.br](https://dados.ufrn.br/). Projeto acadêmico de Engenharia de Software — **não é um ranking oficial da UFRN**.

## 1. Descrição

O sistema coleta cinco conjuntos de dados públicos, trata e relaciona os registros, calcula uma pontuação por docente (Ensino, Pesquisa e Extensão), grava tudo em SQLite e expõe os resultados por uma API REST consumida por um aplicativo Flutter.

## Demo

<img width="720" height="1600" alt="image" src="https://github.com/user-attachments/assets/2f2d3092-8c98-4306-b408-0d57e51cf3d4" />

<img width="720" height="1600" alt="image" src="https://github.com/user-attachments/assets/1a1b8956-c96e-4a7e-8081-3ecec68db3b7" />

## 2. Objetivos

- Coleta e preparação de dados públicos reais (CKAN da UFRN).
- Modelagem relacional e integridade dos dados.
- Metodologia própria, transparente e documentada ([METODOLOGIA.md](METODOLOGIA.md)).
- API REST com Swagger e aplicativo mobile funcional (sem dados fictícios).

## 3. Tecnologias

| Camada | Tecnologias |
|---|---|
| Backend | Python 3.13, FastAPI, Uvicorn, SQLAlchemy 2, SQLite, Pandas, Pydantic v2, Requests |
| Mobile | Flutter / Dart, Material Design 3, Provider, `http`, `fl_chart`, `shared_preferences` (cache) |
| Testes | pytest (31 testes), flutter_test (5 testes) |

## 4. Arquitetura

```
ranking-docente-ufrn/
├── backend/
│   ├── app/
│   │   ├── main.py            # FastAPI
│   │   ├── core/              # config, metodologia (pesos), erros padronizados
│   │   ├── database/          # engine/sessão SQLAlchemy
│   │   ├── models/            # tabelas
│   │   ├── schemas/           # Pydantic (contratos da API)
│   │   ├── routes/            # endpoints
│   │   └── services/
│   │       ├── fetch.py       # COLETA: CKAN → download (fallback: data/raw / CSV manual)
│   │       ├── importers/     # TRATAMENTO + persistência, um módulo por fonte
│   │       ├── scoring.py     # CÁLCULO de notas, estrelas e posições
│   │       ├── reports.py     # relatórios de importação
│   │       └── queries.py     # leitura para a API
│   ├── data/raw/              # CSVs baixados
│   ├── data/processed/reports # relatórios de importação (JSON)
│   ├── scripts/               # importadores independentes + pipeline
│   └── tests/
└── mobile/lib/
    ├── core/ (config, tema, formatação)   ├── models/   (modelos Dart do JSON)
    ├── services/api_service.dart (único ponto HTTP + cache)
    ├── providers/ (estado)                ├── screens/  (5 telas)  └── widgets/
```

Responsabilidades separadas: **coleta** (`fetch.py`) → **tratamento/persistência** (`importers/`) → **cálculo** (`scoring.py`) → **API** (`routes/`) → **apresentação** (Flutter).

## 5. Fontes de dados

URLs reais obtidas pela API CKAN (`/api/3/action/package_show`); colunas inspecionadas nos CSVs e nos dicionários de dados (PDF) do portal.

| Fonte | Chave de ligação | Observação |
|---|---|---|
| [Docentes](https://dados.ufrn.br/dataset/docentes) | `siape` | 2.865 docentes (cadastro mestre) |
| [Avaliação de Docência](https://dados.ufrn.br/dataset/avaliacoes-de-docencia) | **nome** (`id_docente` é interno e muda a cada recontratação) | 205.908 linhas (turma/semestre), 2013–2026 |
| [Indicadores de Pesquisa](https://dados.ufrn.br/dataset/indicadores-de-pesquisa) | `siape` | 2011–2020 (Lattes). O arquivo "2010" é cópia idêntica do de 2011 e é descartado como duplicado |
| [Atividades de Extensão](https://dados.ufrn.br/dataset/atividades-de-extensao) | **nome do coordenador** | só o coordenador é identificado |
| [Produtos de Extensão](https://dados.ufrn.br/dataset/produtos-de-extensao) | `id_atividade` | liga produto → atividade |

Origem, data de publicação no portal, data/hora da importação e contagens ficam na tabela `data_sources` (`GET /sources`) e em `backend/data/processed/reports/*.json`. O SIAPE é usado só internamente e **nunca** é retornado pela API.

Resultado da última importação:

| Fonte | Lidos | Usados | Principais descartes |
|---|---:|---:|---|
| Docentes | 2.865 | 2.865 | — |
| Avaliações | 205.908 | 153.211 | 52.428 de pessoas fora do cadastro de docentes; 148 homônimos |
| Pesquisa | 31.438 | 28.500 | 2.858 duplicados (arquivo 2010); 80 SIAPE fora do cadastro |
| Extensão (atividades) | 55.865 | 29.012 | 9.728 linhas repetidas por local; 8.182 canceladas/não aprovadas; 8.940 coordenadores fora do cadastro |

Cobertura das dimensões: Ensino 2.643 · Pesquisa 2.850 · Extensão 2.108 docentes; 840 pontuações parciais.

## 6. Metodologia e pesos

`Nota final = Ensino × 0,40 + Pesquisa × 0,40 + Extensão × 0,20`, cada dimensão em 0–10. Se uma dimensão não existe para o docente, os pesos restantes são renormalizados e a nota é marcada como **parcial** (nunca zero por falta de dado). Estrelas: ≥9 → 5, ≥8 → 4, ≥7 → 3, ≥5 → 2, <5 → 1.

**Por que 40/40/20?** Ensino e pesquisa são as duas atividades-fim com dados individuais mais completos; a extensão tem cobertura menor (só coordenadores) e, por isso, peso menor. Detalhes, pesos de cada indicador e justificativas: **[METODOLOGIA.md](METODOLOGIA.md)**.

## 7. Modelagem do banco

SQLite (`backend/data/ranking.db`), chaves estrangeiras ativas.

| Tabela | Campos principais | Restrições |
|---|---|---|
| `teachers` | id, external_id (SIAPE), name, name_search, formation, department, category, functional_class, bond, workload, active, has_research_data | `external_id` único; índices em nome e unidade |
| `teaching_evaluations` | teacher_id, year, period, classes_count, students_count, professional_posture, professional_performance, student_self_evaluation | único (docente, ano, período); `students_count > 0` |
| `research_indicators` | teacher_id, year, indicator_type, quantity | único (docente, ano, tipo); `quantity > 0` (zeros não são gravados) |
| `extension_indicators` | teacher_id, year, activity_count, activity_points, product_count | único (docente, ano) |
| `teacher_scores` | teacher_id, teaching/research/extension_score, *_points, final_score, rating, ranking_position, is_partial, calculated_at | `rating` entre 1 e 5; `teacher_id` único; índices em nota e posição |
| `data_sources` | key, name, source_url, dataset_updated_at, last_imported_at, records_imported, records_rejected, status, notes | `key` único |

Ajustes em relação à especificação inicial (campos efetivamente existentes nas fontes): avaliações são agregadas por docente/semestre (`classes_count` extra); pesquisa é armazenada em formato longo com os 36 indicadores reais do CSV; `activity_points` e `has_research_data` foram adicionados para o cálculo e para distinguir "sem registro" de "produção zero".

## 8. Endpoints

Documentação interativa: `http://localhost:8000/docs`. Resposta de sucesso: `{"data": ..., "meta": {page, limit, total, pages}}`. Erro: `{"error": {"code", "message", "details"}}`.

| Método e rota | Descrição |
|---|---|
| `GET /health` | status da API e do banco |
| `GET /ranking` | ranking. Parâmetros: `search`, `department`, `dimension` (`geral`\|`ensino`\|`pesquisa`\|`extensao`), `order` (`desc`\|`asc`), `page`, `limit` (≤100). `position` é sempre a posição global na dimensão |
| `GET /teachers` | lista/pesquisa docentes (`search`, `department`, `page`, `limit`) |
| `GET /teachers/{id}` | perfil completo e resumo das notas |
| `GET /teachers/{id}/scores` | notas por dimensão com posição, e indicadores individuais |
| `GET /analytics/overview` | totais, média, estrelas, histograma, médias e cobertura por dimensão, docentes e média por unidade |
| `GET /methodology` | pesos, fórmula, critérios, limitações |
| `GET /sources` | fontes e datas de atualização |
| `GET /departments` | unidades de lotação (usado no filtro do app) |

## 9. Executar o backend

Requer Python 3.11+.

```bash
cd backend
pip install -r requirements.txt

# 1) Importa as 5 fontes (baixa do portal; usa data/raw se o portal estiver fora) e calcula o ranking
python scripts/run_pipeline.py            # ou: python scripts/run_pipeline.py --offline

# 2) Sobe a API (0.0.0.0 permite acesso do emulador/celular)
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000

# 3) Testes
python -m pytest
```

> O servidor do portal não envia a cadeia completa de certificados TLS; o pacote `truststore` (em `requirements.txt`) faz o Python usar o repositório de certificados do sistema e a verificação TLS permanece ativa. Se a coleta online falhar, a importação usa `data/raw` ou o CSV informado com `--file`.

Scripts independentes (cada um aceita `--file` para CSV manual e `--offline`):
`import_docentes.py`, `import_avaliacoes.py`, `import_pesquisa.py`, `import_extensao.py` (+ `--products`), `calculate_scores.py`. A ordem é: docentes → demais → `calculate_scores.py`. Se uma fonte falhar, o erro é registrado em log/relatório e as demais continuam.

## 10. Executar o aplicativo Flutter

**O app roda sozinho, sem backend e sem internet**: os dados já calculados vão embutidos em `mobile/assets/data/` (`app_data.json` e `teacher_details.json`, gerados a partir do banco pela própria API).

```bash
cd mobile
flutter pub get
flutter run                  # celular ou emulador conectado (ou -d chrome / -d windows)
flutter build apk            # gera o APK para instalar
```

**Atualizar os dados embutidos** (após rodar o pipeline do backend):

```bash
cd backend
python scripts/run_pipeline.py
python scripts/export_app_data.py     # regrava mobile/assets/data/*.json
# depois recompile o app
```

**Modo API (opcional):** para o app consumir o backend em vez dos dados embutidos, informe a URL. Emulador Android usa `http://10.0.2.2:8000`; celular físico, o IP do computador:

```bash
flutter run --dart-define=API_URL=http://192.168.0.10:8000
```

Telas: Início (painel, pódio, filtros), Ranking (busca, unidade, dimensão, ordem, rolagem infinita), Perfil, Análises (4 gráficos) e Metodologia. Testes: `flutter test`.

## 11. Identidade visual

- Paleta baseada no Manual de Identidade Visual da UFRN: Azul 01 `#164194` (cor principal), Azul 02 `#0095DB` (Ensino); Verde `#118938` (Pesquisa) e Vermelho `#A8563C` (Extensão), do brasão. Tema claro apenas (sem modo escuro).
- A marca (barras ascendentes com um círculo dourado) é **original deste projeto**, não é o logotipo oficial da UFRN.
- Ícone, splash nativo e splash animado (`lib/screens/splash_screen.dart`, `lib/widgets/logo_mark.dart`). Para regenerar os assets, a partir de `mobile/`:

```bash
python tool/make_brand_assets.py        # requer Pillow
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

## 12. Limitações e trabalhos futuros

- **Vínculo por nome** (Ensino e Extensão): não há identificador comum; homônimos são descartados e variações de grafia podem causar perda de vínculos.
- **Extensão** considera só o coordenador; quem participa sem coordenar fica sem nota na dimensão.
- **Pesquisa** cobre 2011–2020 e depende do Lattes preenchido. `patente_concedida` e `pedido_exame_patente` têm totais idênticos na fonte (possível duplicação) e vários indicadores são sempre zero.
- **Notas por percentil** medem posição relativa; por construção a média de cada dimensão é ≈5, o que faz ~50% dos docentes terem 1 estrela com os limiares exigidos (<5,0).
- **Pontuação parcial**: um docente com **uma única** dimensão pode aparecer no topo (ex.: só pesquisa). O app sinaliza como "parcial".
- A avaliação discente tem vieses (disciplina, porte da turma); pesos de pesquisa/extensão são escolha deste projeto.
- Não testado em emulador Android neste ambiente (validado em Chrome/web com a API real); configuração de rede Android incluída.
- Futuro: exigir mínimo de dimensões, vínculo por SIAPE se a UFRN publicar, normalização por área do conhecimento, atualização agendada dos dados.
