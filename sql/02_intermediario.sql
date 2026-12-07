-- 1. Pareto: tipos de benefício que somam 80% das concessões
-- Pergunta: quantos tipos de benefício concentram 80% das concessões?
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

-- 2. Percentual de concessões judiciais por UF, com ranking
-- Pergunta: em cada UF da agência concessora, qual a proporção
-- de concessões decorrentes de ação judicial?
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

-- 3. DF comparado ao resto do país
-- Pergunta: como o percentual de concessões judiciais no DF
-- se compara ao do resto do país?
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
