# Benefícios concedidos pelo INSS: consultas SQL básicas

Análise dos benefícios concedidos pelo INSS em **outubro de 2026**, com Python (limpeza) e SQL (consultas) sobre uma base SQLite.

Fonte: [Portal de Dados Abertos do INSS](https://dadosabertos.inss.gov.br), conjunto "Benefícios concedidos".

## Sobre a base

- **749.311** concessões em uma tabela (`beneficios`) no SQLite (`dados/banco.db`).
- Limpeza feita em Python (`notebooks/01_exploracao_e_limpeza.ipynb`): colunas renomeadas, "Zerados" tratado como vazio, datas e valores convertidos.
- Colunas usadas nestas consultas:

| Coluna | Significado |
|---|---|
| `especie`, `especie_cod` | Tipo (espécie) do benefício e seu código |
| `uf` | UF da **Agência da Previdência Social (APS) concessora** (não é a UF de residência do beneficiário) |
| `rmi_sm` | Renda mensal inicial, em salários mínimos |

> **Atenção:** `uf` é a UF da agência que concedeu o benefício, conforme o glossário do INSS. Os resultados por UF mostram **onde o benefício foi concedido**, não onde vivem os beneficiários.

## Consultas

Arquivo: [`01_basico.sql`](01_basico.sql)

### 1. Quantas concessões por tipo de benefício?

```sql
SELECT
    especie,
    especie_cod,
    COUNT(*) AS qtd_tipo
FROM beneficios
GROUP BY especie, especie_cod
ORDER BY 3 DESC;
```

**Validação:** a soma de `qtd_tipo` é 749.311, igual ao total da tabela. Resultado: 26 tipos, cada código com uma única descrição.

**Resultado:** os três maiores tipos reúnem cerca de 67% das concessões.

| Tipo | Concessões | % do total |
|---|---|---|
| Auxílio por incapacidade temporária previdenciária | 279.564 | 37,3% |
| Salário-maternidade | 127.223 | 17,0% |
| Aposentadoria por idade | 99.850 | 13,3% |

### 2. Quantas concessões por UF da agência concessora?

```sql
SELECT
    uf,
    COUNT(*) AS qtd_tipo_uf
FROM beneficios
GROUP BY uf
ORDER BY 2 DESC;
```

**Validação:** a soma é 749.311, sem valores nulos em `uf`. Resultado: 27 UFs.

**Resultado:**

| UF (agência) | Concessões | % do total |
|---|---|---|
| São Paulo | 132.593 | 17,7% |
| Distrito Federal | 113.293 | 15,1% |
| Minas Gerais | 73.514 | 9,8% |

O **Distrito Federal aparece em 2º lugar**, à frente de Minas Gerais, da Bahia e do Rio de Janeiro, apesar de ter população bem menor. Como `uf` é a UF da agência, isso indica concentração de concessões processadas por agências do DF, e não necessariamente de beneficiários que moram lá.

### 3. Qual o valor médio (em salários mínimos) por tipo de benefício?

```sql
SELECT
    especie,
    especie_cod,
    ROUND(AVG(rmi_sm), 2) AS media_salario,
    COUNT(*) AS qtd,
    COUNT(rmi_sm) AS qtd_com_valor
FROM beneficios
GROUP BY especie, especie_cod
ORDER BY 3 DESC;
```

**Validação:** `qtd` e `qtd_com_valor` são iguais em todos os tipos, ou seja, não há valores vazios entre as concessões. Os amparos assistenciais (idoso e pessoa com deficiência) têm média exata de 1,0 SM, como esperado.

**Resultado:** os maiores valores médios vêm de tipos muito pequenos (síndrome congênita do Zica, 4,02 SM com 29 concessões; pensão de ex-combatente, 3,88 SM com 4), então não servem para comparação. Entre os tipos de grande volume:

| Tipo | Concessões | Média (SM) |
|---|---|---|
| Aposentadoria por tempo de contribuição | 20.945 | 2,26 |
| Auxílio por incapacidade temporária previdenciária | 279.564 | 1,29 |
| Aposentadoria por idade | 99.850 | 1,26 |

O tipo mais frequente paga em média pouco acima do piso, enquanto a aposentadoria por tempo de contribuição, bem menos frequente, paga quase o dobro.

## Como rodar

1. Criar o ambiente e instalar as dependências: `pip install -r requirements.txt`.
2. Baixar a planilha do portal e salvá-la em `dados/` (a pasta não vai para o GitHub).
3. Rodar `notebooks/01_exploracao_e_limpeza.ipynb` para gerar `dados/banco.db`.
4. Abrir `01_basico.sql` no VS Code (extensão SQLite) e executar cada consulta selecionando o trecho.

## Próximos passos

- Pareto: quantos tipos somam 80% das concessões.
- Percentual de concessões judiciais por UF, com ranking.
- Comparação do DF com a média do Brasil.
- Consultas intermediárias (Pareto, percentual judicial por UF e DF contra o resto do país): [`README_consultas_intermediarias.md`](README_consultas_intermediarias.md).
