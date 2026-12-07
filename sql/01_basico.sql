-- 1. Concessões por tipo de benefício
-- Pergunta: quantas concessões houve em cada tipo de benefício?
SELECT 
    especie, 
    especie_cod,
    COUNT(*) AS qtd_tipo
FROM beneficios
GROUP BY especie, especie_cod
ORDER BY 3 DESC;

-- Teste da consulta 1: a soma deve bater com 749311 
-- WITH tb_tipo_beneficio AS (
--     SELECT 
--         especie, 
--         especie_cod,
--         COUNT(*) AS qtd_tipo
--     FROM beneficios
--     GROUP BY especie, especie_cod
--     ORDER BY 3 DESC
-- )

-- SELECT SUM(qtd_tipo) FROM tb_tipo_beneficio


-- 2. Concessões por UF
-- Pergunta: quantas concessões houve em cada UF da agência concessora?
-- Obs.: UF = sigla da UF da APS concessora, conforme o glossário.
SELECT 
    uf,
    COUNT(*) AS qtd_tipo_uf
FROM beneficios
GROUP BY uf
ORDER BY 2 DESC;

-- Teste da consulta 2: soma deve bater com 749311
-- SELECT SUM(qtd_tipo_uf) FROM (
--     SELECT 
--         uf,
--         COUNT(*) qtd_tipo_uf
--     FROM beneficios
--     GROUP BY uf
--     ORDER BY 2 DESC
-- )AS t;


-- 3. Valor médio da RMI por tipo de benefício
-- Pergunta: qual o valor médio inicial (em salários mínimos) de cada tipo?
-- Obs.: AVG ignora valores vazios, por isso qtd_com_valor mostra
-- em quantas linhas a média foi realmente calculada.
SELECT 
    especie, 
    especie_cod, 
    ROUND(AVG(rmi_sm), 2) AS media_salario,
    COUNT(*) AS qtd,
    COUNT(rmi_sm) AS qtd_com_valor 
    FROM beneficios  
GROUP BY especie, especie_cod
ORDER BY 3 DESC;
