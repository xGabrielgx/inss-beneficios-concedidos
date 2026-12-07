# Benefícios concedidos pelo INSS: consultas SQL intermediárias

Continuação da análise dos benefícios concedidos pelo INSS em **outubro de 2026** (749.311 concessões, tabela `beneficios` no SQLite). As consultas básicas estão em [`README_consultas_basicas.md`](README_consultas_basicas.md), que também explica a base e a limpeza feita em Python.

Fonte: [Portal de Dados Abertos do INSS](https://dadosabertos.inss.gov.br), conjunto "Benefícios concedidos".

**O que estas consultas treinam:** CTEs encadeadas, funções de janela (`SUM() OVER`, `ROW_NUMBER() OVER`, `RANK() OVER`) e `CASE WHEN` dentro de agregação.

## Sobre as colunas

| Coluna | Significado |
|---|---|
| `especie`, `especie_cod` | Tipo (espécie) do benefício e seu código |
| `uf` | UF da **Agência da Previdência Social (APS) concessora** (não é a UF de residência do beneficiário) |
| `despacho` | Descrição do despacho da concessão (por exemplo, "CONCESSAO DECORRENTE DE ACAO JUDICIAL") |

> **Atenção:** `uf` é a UF da agência que concedeu o benefício, conforme o glossário do INSS. Os resultados por UF mostram **onde o benefício foi concedido**, não onde vivem os beneficiários.

## Consultas

Arquivo: [`02_intermediario.sql`](02_intermediario.sql)

### 1. Pareto: quantos tipos de benefício somam 80% das concessões?

```sql
WITH tb_qtd_beneficio AS (
    SELECT
        especie,
        especie_cod,
        COUNT(*) AS qtd_tipo
    FROM beneficios
    GROUP BY especie, especie_cod
),

tb_acumulado AS (
    SELECT
        *,
        SUM(qtd_tipo) OVER (ORDER BY qtd_tipo DESC) AS acumulado,
        SUM(qtd_tipo) OVER() AS total
    FROM tb_qtd_beneficio
),

tb_percentual AS (
    SELECT
        *,
        ROUND((acumulado * 100.0/ total), 2) AS percentual,
        ROW_NUMBER() OVER (ORDER BY qtd_tipo DESC) AS row_num
    FROM tb_acumulado
)

SELECT
    MAX(row_num) AS qtd_tipo_beneficio
FROM tb_percentual
WHERE acumulado - qtd_tipo < total * 0.8;
```

**Como funciona:** a primeira CTE conta as concessões por tipo. A segunda usa `SUM() OVER` para somar o acumulado do maior para o menor tipo e o total geral (`OVER ()` soma a tabela inteira, sem agrupar as linhas). A terceira calcula o percentual acumulado e numera os tipos com `ROW_NUMBER()`. A consulta final mantém os tipos em que o acumulado **antes da própria linha** (`acumulado - qtd_tipo`) ainda estava abaixo de 80%, para incluir o tipo que cruza essa marca, e pega o maior `row_num`.

**Validação:**
- O `100.0` evita a divisão inteira do SQLite (`279564 * 100 / 749311` dá 37, não 37,31).
- O filtro fica na consulta final porque o `WHERE` roda antes das funções de janela e não enxerga `acumulado` na mesma etapa.
- O `ROW_NUMBER()` precisa do mesmo `DESC` do acumulado. Sem ele, o `MAX` dá 26 em vez de 5.

**Resultado:** **5 dos 26 tipos concentram 82,65% das concessões.** Os 4 primeiros somam 77,28%, ainda abaixo de 80%.

| Tipo | Concessões | % acumulado |
|---|---|---|
| Auxílio por incapacidade temporária previdenciária | 279.564 | 37,31% |
| Salário-maternidade | 127.223 | 54,29% |
| Aposentadoria por idade | 99.850 | 67,61% |
| Amparo social à pessoa portadora de deficiência | 72.397 | 77,28% |
| Pensão por morte previdenciária | 40.265 | 82,65% |

### 2. Qual o percentual de concessões judiciais por UF, com ranking?

```sql
WITH tb_concessao_uf AS (
    SELECT
        uf,
        COUNT(*) AS total_concessao,
        SUM(CASE
                WHEN despacho = 'CONCESSAO DECORRENTE DE ACAO JUDICIAL' THEN 1
                ELSE 0 END) AS total_judiciais
    FROM beneficios
    GROUP BY uf
),

tb_percentual_uf AS (
    SELECT
        *,
        ROUND((total_judiciais * 100.0 / total_concessao), 2) AS percentual_uf
    FROM tb_concessao_uf
)

SELECT
    *,
    RANK() OVER (ORDER BY percentual_uf DESC) AS ranking
FROM tb_percentual_uf
ORDER BY ranking;
```

**Como funciona:** a primeira CTE conta o total de concessões e, com `SUM(CASE WHEN ... THEN 1 ELSE 0 END)`, o total de judiciais por UF. A segunda calcula o percentual. A consulta final numera as UFs com `RANK()`. O percentual fica numa CTE anterior porque um alias não pode ser usado no mesmo `SELECT` em que foi criado.

**Validação:**
- Os valores de `despacho` foram conferidos antes de filtrar. Só `CONCESSAO DECORRENTE DE ACAO JUDICIAL` (132.827 linhas) indica decisão judicial. Existe também `ACORDO EXTRAJUDICIAL/PACIFICA` (54 linhas), que **não** é decisão judicial e entraria por engano num `LIKE '%JUDICIAL%'`. Por isso o filtro é por igualdade exata.
- A soma de `total_judiciais` das 27 UFs dá 132.827, igual ao total de linhas com esse despacho.
- `RANK()` dá a mesma posição a UFs empatadas (e pula a seguinte). O `ROW_NUMBER()` desempataria de forma arbitrária. Nos dados atuais não há empate. O ranking usa o percentual já arredondado em 2 casas.

**Resultado:**

| Ranking | UF (agência) | Concessões | Judiciais | % judicial |
|---|---|---|---|---|
| 1 | Amapá | 2.515 | 1.098 | 43,66% |
| 2 | Rondônia | 5.371 | 2.211 | 41,17% |
| 3 | Tocantins | 4.508 | 1.728 | 38,33% |
| ... | ... | ... | ... | ... |
| 26 | São Paulo | 132.593 | 12.869 | 9,71% |
| 27 | Distrito Federal | 113.293 | 2.670 | 2,36% |

Amapá, Rondônia e Tocantins lideram, mas com poucas concessões no total (entre 2,5 mil e 5,4 mil), então o percentual alto vem de uma base pequena. O **Distrito Federal fica em último**, apesar de ser o 2º em volume de concessões (consulta 2 das básicas).

### 3. Como o DF se compara ao resto do país?

```sql
WITH tb_comparacao_df AS (
    SELECT
        uf,
        COUNT(*) AS total_concessao,
        SUM(CASE
            WHEN despacho = 'CONCESSAO DECORRENTE DE ACAO JUDICIAL' THEN 1
            ELSE 0 END) AS total_judiciais
    FROM beneficios
    GROUP BY uf
),

tb_grupo AS (
    SELECT
        *,
        CASE
            WHEN uf = 'DISTRITO FEDERAL' THEN 'DF'
            ELSE 'Resto do Brasil'
        END AS grupo
    FROM tb_comparacao_df
)

SELECT 
    grupo,
    SUM(total_concessao) AS total_concessoes,
    SUM(total_judiciais) AS total_judiciais,
    ROUND((SUM(total_judiciais) * 100.0 / SUM(total_concessao)), 2) AS percentual
FROM tb_grupo
GROUP BY grupo
ORDER BY percentual DESC;
```

**Como funciona:** a primeira CTE repete o cálculo por UF da consulta 2. A segunda classifica cada UF em `DF` ou `Resto do Brasil` com `CASE WHEN`. A consulta final soma as concessões e as judiciais de cada grupo e só então calcula o percentual.

**Validação:**
- O "resto do Brasil" é calculado de forma **global** (judiciais das 26 UFs ÷ concessões das 26 UFs), e não pela média das 26 taxas, que daria ao Amapá o mesmo peso de São Paulo. O DF fica fora do grupo de comparação para não ser comparado consigo mesmo.
- Os totais fecham: 113.293 + 636.018 = 749.311 concessões, e 2.670 + 130.157 = 132.827 judiciais.
- Numa versão anterior, a consulta final não usava `SUM`. O SQLite não deu erro e devolveu os valores de uma linha qualquer de cada grupo (no "Resto do Brasil", os números do Acre). Só a conferência dos totais revelou o problema.

**Resultado:**

| Grupo | Concessões | Judiciais | % judicial |
|---|---|---|---|
| DF | 113.293 | 2.670 | 2,36% |
| Resto do Brasil | 636.018 | 130.157 | 20,46% |

No DF, cerca de 1 em cada 42 concessões vem de ação judicial. Fora do DF, é cerca de 1 em cada 5, quase 9 vezes mais. Os dados mostram **onde** o benefício foi concedido, mas não explicam **por que** o DF tem tão poucas concessões judiciais.

## Como rodar

1. Seguir os passos do [`README_consultas_basicas.md`](README_consultas_basicas.md) para gerar `dados/banco.db`.
2. Abrir `02_intermediario.sql` no VS Code (extensão SQLite) e executar cada consulta selecionando o trecho.

## Próximos passos

- Os gráficos feitos a partir destas consultas estão em [`notebooks/02_graficos.ipynb`](../notebooks/02_graficos.ipynb), e as imagens, em [`imagens/`](../imagens/).
