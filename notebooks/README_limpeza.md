# Limpeza da base: benefícios concedidos pelo INSS (outubro/2026)

Notebook: [01_exploracao_e_limpeza.ipynb](01_exploracao_e_limpeza.ipynb)

## Base de origem

- Fonte: Portal de Dados Abertos do INSS, "Benefícios concedidos" (BG SUIBE), extração de 24/11/2026.
- Competência única: 202610. Datas de despacho de 01 a 31/10/2026.
- Original: 749.315 linhas x 26 colunas, sendo 3 linhas de rodapé (fonte e data da extração).
- Leitura: o Excel foi lido com `dtype=str` e `header=1` e regravado em CSV (UTF-8, vírgula). O CSV é lido com `dtype=str` para preservar zeros à esquerda (códigos como `000` e `01001050`) a conversão é feita na primeira célula do notebook.

## Resultado final

**749.311 linhas x 28 colunas.** São as 26 originais, menos `municipio_cod_nome`, mais `municipio_cod`, `municipio` e `idade_concessao`.

| Tipo | Colunas |
|---|---|
| datetime | `dt_nascimento`, `dt_cessacao_beneficio`, `dt_despacho_beneficio`, `dt_inicio_beneficio` |
| float | `rmi_sm` |
| inteiro | `qt_anos_contribuicao`, `idade_concessao` |
| texto | as demais (inclusive códigos) |

Nulos finais: `cnae_cod` 749.185; `grau_instrucao` 523.774; `dt_cessacao_beneficio` 318.874; `cid_cod` 421.941; `cid` 421.944. As demais colunas não têm nulos.

## Decisões tomadas

| Tema | Decisão | Motivo |
|---|---|---|
| Rodapé | Removidas 3 linhas (fonte e data da extração) | Não são concessões |
| Nomes das colunas | 26 colunas renomeadas: `_cod` para códigos, `dt_` para datas, minúsculas, sem acento. `rim_sm` corrigido para `rmi_sm` | Padronização e SQL mais simples |
| Competência | `competencia_cod` mantida como texto | Projeto de um único mês |
| APS | `aps` ficou só com o nome da agência | O código embutido coincidia com `aps_cod` em 100% das linhas |
| Município | `municipio_cod_nome` separada em `municipio_cod` (texto, 5 dígitos) e `municipio` | Uma informação por coluna |
| Marcador de "não informado" | **Nulo** quando o marcador indica dado ausente ou inválido (`000000`, `ZERADO`, `9999`, `00 - INVÁLIDO`). Quando o texto "NÃO INFORMADO" indica ausência de vínculo ou de acordo, e não dado faltando, é mantido como categoria (ver as duas linhas abaixo) | Evita misturar marcadores de ausência, sem apagar categorias que têm significado próprio |
| `dependente_recebedor` | "NÃO INFORMADO" mantido (587.320 linhas, 78,4%) | Indica que o recebedor não é dependente (é o próprio titular), e não dado faltando. Mantido como categoria |
| `pais_acordo` | "NÃO INFORMADO" mantido (749.098 linhas, 99,97%) | Indica que não há acordo internacional. Só 213 linhas têm país |
| CID | `000000` / `ZERADO` e o código `00` (1 linha) viraram nulo | Marcadores de ausência |
| `cnae_cod` | `9999` virou nulo | 99,98% das linhas; coluna sem informação útil |
| `grau_instrucao` | `00 - INVÁLIDO` virou nulo | 69,9% das linhas |
| `rmi_sm` | Convertida para número (decimal com ponto), sem nulos | Valor em salários mínimos |
| `qt_anos_contribuicao` | Convertida para inteiro; `0` mantido como "sem contribuição registrada" | Valor legítimo em benefícios assistenciais e salário-maternidade |
| Datas | Quatro colunas convertidas para datetime, sem erros e sem alteração de nulos | Permitir cálculo e filtro por período |
| `idade_concessao` | (`dt_despacho_beneficio` − `dt_nascimento`) em dias ÷ 365,25, truncada em anos completos | Todas as linhas despacham em outubro/2026; evita idade negativa |
| Espécie vazia | 1 linha removida (`especie_cod` = `000`) | Sem espécie, não entra em nenhuma análise por tipo de benefício |
| Espécie: código e nome | Verificado: cada `especie_cod` tem um único `especie` e vice-versa | Garante que agrupar pelo código ou pelo nome dá o mesmo resultado |
| Despacho: código e nome | Verificado: cada `despacho_cod` tem um único `despacho` e vice-versa (16 despachos) | Garante que agrupar pelo código ou pelo nome dá o mesmo resultado, importante para contar as concessões judiciais |
| Duplicadas | 42 pares (84 linhas) mantidos | A base não tem identificador da pessoa; podem ser concessões distintas |
| Valores atípicos | Mantidos e documentados | Não há como confirmar erro sem a fonte |

## Limitações da base

**Colunas com pouca informação**

- `cnae_cod`: 99,98% era `9999`. As 126 linhas com CNAE real têm todas escolaridade inválida. A coluna não serve para análise.
- `grau_instrucao`: cerca de 70% inválido, e a ausência não é aleatória. O marcador aparece em quase todas as espécies, mas pesa mais em auxílio por incapacidade temporária (52,9% dos inválidos contra 37,3% da base) e menos em aposentadorias e pensão por morte. Qualquer análise por escolaridade seria enviesada.
- `cid`: cerca de 56% das concessões não têm CID informado. Três linhas com `cid_cod` = `C141` ficaram sem descrição, porque esse código não consta na tabela de descrições.
- `pais_acordo`: serve apenas para identificar as 213 concessões com acordo internacional. Para qualquer outra análise não traz informação.
- `dependente_recebedor`: em consultas sobre dependentes, filtrar `<> 'NÃO INFORMADO'` para olhar só quem de fato é dependente.

**Valores atípicos mantidos**

- `rmi_sm`: 81 linhas acima de 6 salários mínimos (0,011%), máximo de 23,87.
- `qt_anos_contribuicao`: 35,3% das linhas têm 0 (real: concentrado em salário-maternidade, 31%, amparo à pessoa com deficiência, 27%, e amparo ao idoso, 15%). 63 linhas passam de 50 anos de contribuição (máximo 90).
- `idade_concessao`: máximo de 121 anos, com 2 linhas acima de 110. Não há idades negativas.
- Idade incompatível com a regra da espécie (abaixo de 50 anos): 629 linhas, sendo 118 aposentadorias por idade, 50 amparos ao idoso e 461 aposentadorias por tempo de contribuição.

**Inconsistências entre datas**

- Cessação anterior ao início do benefício: 19 linhas (0,003%).
- Nascimento posterior ao início do benefício: 371 linhas (0,05%).
- `dt_inicio_beneficio` chega a 1961: são pagamentos retroativos, não erro. Quem filtrar por data de início deve considerar isso.

**Duplicidade**

- 42 pares de linhas idênticas, concentrados em aposentadoria por idade (38) e amparo ao idoso (26). Os demais ficam em amparo à pessoa com deficiência (8), pensão por morte previdenciária (6) e 2 cada em aposentadoria por tempo de contribuição, salário-maternidade e auxílio acidente previdenciário.

## Como interpretar alguns campos

- `uf` é a UF da **agência concessora**, não a do domicílio do segurado (o DF aparece em 2º lugar, com cerca de 113 mil concessões).
- `dt_cessacao_beneficio` (DCB) é a data **prevista** de cessação. Tem cerca de 318 mil vazios (42,6%), que correspondem a benefícios sem data de término prevista.
- Concessões por decisão judicial ("CONCESSAO DECORRENTE DE ACAO JUDICIAL"): cerca de 132 mil.
- `ramo_atividade`: "IRRELEVANTE" (63.280 linhas, 8,4%) é uma categoria da própria base e foi mantida.
- `classificador_pa`: "00 - SEM PENSÃO ALIMENTÍCIA" (99,8%) é um valor legítimo, não ausência de dado.
- O recorte é de um único mês de concessão; não permite comparar períodos.
