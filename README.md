# Benefícios concedidos pelo INSS em outubro de 2026

Análise com SQL e Python dos benefícios concedidos pelo INSS em outubro de 2026: que tipos foram concedidos, em quais estados, quantos por decisão judicial e como o Distrito Federal se compara ao resto do país.

## Pergunta do projeto

Como se distribuíram os benefícios concedidos pelo INSS em outubro de 2026: que tipos, em quais estados, quantos por decisão judicial, e como o DF se compara com o resto do país?

## Base de dados

- **Fonte:** [Portal de Dados Abertos do INSS](https://dadosabertos.inss.gov.br), conjunto "Benefícios concedidos".
- **Período:** outubro de 2026.
- **Tamanho:** 749.311 concessões.
- **Documentação usada:** glossário dos dados e dicionário de espécies de benefícios, do mesmo portal.

A planilha original (~100 MB) não está no repositório. Veja "Como rodar".

## Principais achados

### 1. Poucos tipos de benefício concentram mais de 80% das concessões

Cinco tipos de benefício somam 82,65% das concessões do mês. Só o auxílio por incapacidade temporária previdenciário tem 279.564 concessões, 37,3% do total.

![Concessões por tipo de benefício](imagens/01_concessoes_por_tipo.png)

![Pareto das concessões](imagens/02_pareto.png)

### 2. A judicialização varia muito entre os estados

O Amapá lidera, com 43,7%, mas com apenas 2.515 concessões no mês, então o percentual vem de uma base pequena.

![Concessões judiciais por UF](imagens/03_judicial_por_uf.png)

### 3. As agências do DF têm a menor taxa judicial do país

Nas agências do DF, 2,4% das concessões são judiciais (2.670 em 113.293). No resto do Brasil, o índice é de 20,5% (130.157 em 636.018), cerca de 8,7 vezes maior. Os dados mostram onde a concessão foi processada, mas não explicam por que a taxa é tão baixa.

## Ferramentas

Python (pandas, matplotlib), SQLite, SQL (CTE, funções de janela, `RANK`, `SUM() OVER`) e Jupyter.

## Estrutura do projeto

```
inss-beneficios-concedidos/
├── README.md
├── requirements.txt
├── dados/        (planilhas e banco: não versionados)
├── notebooks/
│   ├── 01_exploracao_e_limpeza.ipynb
│   └── 02_graficos.ipynb
├── sql/
│   ├── 01_basico.sql
│   └── 02_intermediario.sql
└── imagens/
```

Detalhes de cada etapa:
- [Limpeza dos dados](notebooks/README_limpeza.md)
- [Consultas básicas](sql/README_consultas_basicas.md)
- [Consultas intermediárias](sql/README_consultas_intermediarias.md)

## Como rodar

1. Clone o repositório e instale as dependências:
   ```bash
   pip install -r requirements.txt
   ```
2. Baixe a planilha de benefícios concedidos de outubro de 2026 no portal de dados abertos do INSS e salve em `dados/` com o nome `concedidos_2026_10.xlsx`.
3. Execute `notebooks/01_exploracao_e_limpeza.ipynb`, que limpa os dados e gera o banco `dados/banco.db`.
4. Rode as consultas de `sql/` no banco gerado, se quiser.
5. Execute `notebooks/02_graficos.ipynb`, que salva os gráficos em `imagens/`.

## Observações

- A análise cobre um único mês, então os resultados não indicam tendência.
- "Concessão judicial" refere-se ao despacho "Concessão decorrente de ação judicial".
- O percentual do resto do Brasil exclui o DF; a média nacional (17,7%) o inclui.
- `uf` é a UF da agência (APS) que concedeu o benefício, e não a do beneficiário. Os resultados por UF mostram onde a concessão foi processada.
- Os códigos 87 e 88 aparecem no dicionário do INSS como "Amparo Social Pessoa Portadora Deficiência" e "Amparo Social ao Idoso". Nos gráficos usei a sigla BPC (Benefício de Prestação Continuada), nome atual desses benefícios.

## Uso de IA

Usei o Claude (Anthropic) ao longo de todo o projeto, como orientador e também para gerar trechos de código, principalmente na formatação dos gráficos. As consultas SQL, as decisões de análise e a interpretação dos resultados são minhas, com o Claude conferindo e orientando. Revisei cada trecho do repositório e consigo explicá-lo.

## Autor

Gabriel Xavier · [LinkedIn](https://www.linkedin.com/in/gxds/) · [GitHub](https://github.com/xGabrielgx)