# Metodologia — Ranking Docente UFRN

Todos os parâmetros abaixo estão em `backend/app/core/methodology.py` (fonte única usada pelo cálculo, pela API `/methodology` e pelo app).

## 1. Visão geral

Cada docente recebe até três notas de 0 a 10 (Ensino, Pesquisa, Extensão) e uma nota final:

```
Nota final = Ensino × 0,40 + Pesquisa × 0,40 + Extensão × 0,20
```

| Dimensão | Peso | Justificativa |
|---|---:|---|
| Ensino | 40% | Atividade-fim com dado individual abrangente (2013–2026) |
| Pesquisa | 40% | Atividade-fim com dado individual (Lattes) para quase todos os docentes |
| Extensão | 20% | Cobertura menor (só coordenadores) e dado menos padronizado |

**Dimensão indisponível.** Não existindo dado para uma dimensão, ela não vira zero: os pesos das disponíveis são renormalizados e a nota é marcada como **parcial**.
Ex.: Ensino 9 e Pesquisa 8, sem Extensão → `9×0,5 + 8×0,5 = 8,5` (parcial).

**Estrelas** (sobre a nota não arredondada): ≥ 9,0 → 5 · ≥ 8,0 → 4 · ≥ 7,0 → 3 · ≥ 5,0 → 2 · < 5,0 → 1.
**Ordenação**: nota final decrescente; empate desfeito pelo nome.

## 2. Ligação entre as fontes

| Fonte | Como se liga ao docente | Tratamento |
|---|---|---|
| Docentes | `siape` (chave) | duplicados por SIAPE descartados |
| Pesquisa | `siape` | ligação oficial |
| Avaliação de docência | nome normalizado (sem acento, maiúsculo, espaços únicos) | só nomes **únicos** no cadastro; homônimos descartados. `id_docente` não serve: um mesmo nome aparece com vários ids ao longo do tempo |
| Extensão | nome do coordenador normalizado | idem; produtos ligam às atividades por `id_atividade` |

Registros de pessoas que não constam no cadastro de docentes (ex-docentes, técnicos, externos) são descartados e contabilizados nos relatórios de importação.

## 3. Ensino

Fonte: Avaliação de Docência. Escala original dos indicadores: **0 a 10** (verificada nos dados: postura 0–10, atuação 0,5–10). A autoavaliação do aluno **não** é usada: metade dos registros é nula e mede o aluno, não o docente.

1. Por turma-semestre: `v = média(postura_profissional_media, atuacao_profissional_media)`.
2. Peso: `w = qtd_discentes × 0,5^(idade / 3 anos)`, em que `idade` é a distância ao semestre mais recente da base. Turmas grandes pesam mais e semestres recentes pesam mais, sem descartar o histórico.
3. Encolhimento (evita nota extrema com poucos alunos): `M = (Σ w·v + 15·μ) / (Σ w + 15)`, com `μ` a média geral ponderada (≈ 9,22). Equivale a 15 "discentes virtuais" com a nota média.
4. **Nota de Ensino = percentil de M** entre os docentes avaliados, em 0–10.

*Por que percentil?* As médias reais são muito concentradas (≈ 9,2 ± 0,4). Sem normalizar, Ensino teria desvio-padrão ~7× menor que as outras dimensões e o peso de 40% seria apenas nominal. O valor M (0–10) continua visível no perfil.

## 4. Pesquisa

Fonte: Indicadores de Pesquisa (Lattes), 2011–2020, formato docente × ano com 36 contadores. Os nomes dos indicadores vêm do CSV real; os que não têm peso definido são ignorados com aviso no relatório.

**Pontos** = Σ (quantidade × peso do indicador), somados em todos os anos disponíveis. **Nota = percentil dos pontos** entre os 2.850 docentes com registro, em 0–10 (empates recebem o percentil médio).

Critério dos pesos: relevância acadêmica relativa (estrato Qualis, tipo de produto, esforço de orientação/banca), em escala em que um artigo A1 = 10.

| Grupo | Indicador: pontos |
|---|---|
| Artigos (Qualis) | A1: 10 · A2: 8 · B1: 6 · B2: 4 · B3: 3 · B4: 2 · B5: 1 · C: 0,5 · sem Qualis: 1 |
| Eventos | trabalho completo: 1,5 · resumo expandido: 0,7 · resumo: 0,3 |
| Livros | publicado: 8 · organizado/editado: 4 · capítulo: 3 · tradução: 2 |
| Bancas | graduação: 0,3 · especialização: 0,4 · mestrado: 0,8 · doutorado: 1,2 · qualif. mestrado: 0,5 · qualif. doutorado: 0,8 |
| Orientações | TCC: 1 · IC concluída: 1,5 · IC em andamento: 0,5 |
| Produção técnica/artística | patente concedida: 10 · pedido de exame de patente: 3 · programa de computador: 4 · cultivar: 8 · desenho industrial: 4 · marca: 2 · topografia de circuito: 4 · produto tecnológico: 3 · processo/técnica: 3 · partitura: 2 · produção artístico-cultural: 2 |

Quem tem registro e produção total zero fica com nota baixa (percentil), não com "indisponível": a base traz uma linha por docente e ano, portanto zero é um valor observado. Docentes sem nenhuma linha ficam sem a dimensão.

## 5. Extensão

Fontes: Atividades e Produtos de Extensão. Só o **coordenador** é identificado.

- Atividades consideradas: situação `CONCLUÍDA`, `EM EXECUÇÃO`, `PENDENTE DE RELATÓRIO`, `APROVADO COM/SEM RECURSOS`. Canceladas, removidas, não aprovadas e propostas devolvidas são descartadas, assim como anos futuros. Linhas repetidas por local de realização são unificadas por `id_atividade`.
- Pontos por atividade conforme o tipo: Programa 1,5 · Projeto 1 · Curso 1 · Produto 1 · Evento 0,5 · Prestação de serviços 0,5; mais 0,5 por produto gerado (tabela de produtos).
- Decaimento temporal com meia-vida de 5 anos (`0,5^((ano atual − ano)/5)`).
- **Nota = percentil dos pontos** entre docentes com ao menos uma atividade coordenada. Quem nunca coordenou fica com a dimensão **indisponível** (ausência de coordenação não prova ausência de participação), e não com zero.

## 6. Resultados e propriedades

- 2.865 docentes classificados; 840 com nota parcial (faltando ao menos uma dimensão).
- Como cada dimensão é um percentil, sua média é ≈ 5; a nota final média é ≈ 4,9. Estrelas: 1★ 1.451 · 2★ 1.010 · 3★ 270 · 4★ 116 · 5★ 18.
- A nota expressa **posição relativa** dentro da UFRN, não qualidade absoluta: um docente com média de ensino 9,5/10 pode ficar abaixo da mediana no percentil.

## 7. Limitações

1. Ligação por nome em Ensino e Extensão (homônimos descartados; variações de grafia podem perder vínculos).
2. Extensão considera apenas coordenadores.
3. Pesquisa cobre 2011–2020 e depende do preenchimento do Lattes; `patente_concedida` e `pedido_exame_patente` têm totais idênticos na fonte e vários indicadores são sempre zero.
4. A avaliação discente é percepção, sujeita a vieses (disciplina, porte e obrigatoriedade).
5. Pesos e fórmulas são decisões deste projeto; áreas do conhecimento têm padrões de publicação diferentes e não foram normalizadas.
6. Docentes com uma única dimensão podem ocupar posições altas; a interface os identifica como "parcial".
7. Os dados refletem o momento da importação (ver `GET /sources`).
