-- =====================================================================
-- Sacolão: consultas de exemplo (PostgreSQL)
-- No site, os valores fixos viram parâmetros (%s) do driver.
-- =====================================================================

-- 1) Estoque atual de cada produto (atributo DERIVADO qtd_estoque)
--    = soma dos lotes recebidos - soma do que foi vendido
SELECT p.codigo, p.nome, p.variedade,
       COALESCE((SELECT SUM(l.qtd_recebida) FROM lote l
                 WHERE l.cod_produto = p.codigo), 0)
     - COALESCE((SELECT SUM(i.quantidade) FROM item_compra i
                 WHERE i.cod_produto = p.codigo), 0) AS qtd_estoque
FROM produto p
ORDER BY p.nome, p.variedade;

-- 2) Quantidade restante em cada lote
SELECT p.nome, p.variedade, l.data_chegada, l.data_validade,
       l.qtd_recebida - COALESCE(SUM(i.quantidade), 0) AS qtd_restante
FROM lote l
JOIN produto p ON p.codigo = l.cod_produto
LEFT JOIN item_compra i ON i.cod_produto  = l.cod_produto
                      AND i.data_chegada = l.data_chegada
GROUP BY p.nome, p.variedade, l.cod_produto, l.data_chegada, l.data_validade, l.qtd_recebida
ORDER BY l.data_validade;

-- 3) Lotes que vencem nos próximos 3 dias e ainda têm mercadoria
SELECT p.nome, p.variedade, l.data_chegada, l.data_validade,
       l.qtd_recebida - COALESCE(SUM(i.quantidade), 0) AS qtd_restante
FROM lote l
JOIN produto p ON p.codigo = l.cod_produto
LEFT JOIN item_compra i ON i.cod_produto  = l.cod_produto
                      AND i.data_chegada = l.data_chegada
WHERE l.data_validade BETWEEN CURRENT_DATE AND CURRENT_DATE + 3
GROUP BY p.nome, p.variedade, l.cod_produto, l.data_chegada, l.data_validade, l.qtd_recebida
HAVING l.qtd_recebida - COALESCE(SUM(i.quantidade), 0) > 0
ORDER BY l.data_validade;

-- 4) Produtos que nunca foram vendidos
SELECT p.codigo, p.nome, p.variedade
FROM produto p
WHERE NOT EXISTS (SELECT 1 FROM item_compra i WHERE i.cod_produto = p.codigo);

-- 5) Faturamento por produto
SELECT p.nome, p.variedade,
       SUM(i.quantidade * i.preco_unitario) AS faturamento
FROM item_compra i
JOIN produto p ON p.codigo = i.cod_produto
GROUP BY p.codigo, p.nome, p.variedade
ORDER BY faturamento DESC;

-- 6) Compras de um cliente, com o valor total (DERIVADO) de cada uma
SELECT v.codigo, v.data_hora, v.forma_pagamento,
       SUM(i.quantidade * i.preco_unitario) AS valor_total
FROM compra v
JOIN item_compra i ON i.cod_compra = v.codigo
WHERE v.cpf_cliente = '12345678901'
GROUP BY v.codigo, v.data_hora, v.forma_pagamento
ORDER BY v.data_hora;

-- 7) Buscar produto pelo nome ou por um nome alternativo
SELECT DISTINCT p.codigo, p.nome, p.variedade, p.preco_atual
FROM produto p
LEFT JOIN produto_nome_alternativo a ON a.cod_produto = p.codigo
WHERE p.nome ILIKE '%aipim%' OR a.nome_alternativo ILIKE '%aipim%'
ORDER BY p.nome;

-- 8) Itens vendidos e o fornecedor de cada um
--    (item_compra -> lote -> fornecedor)
SELECT v.codigo AS compra, p.nome AS produto, p.variedade,
       fo.nome AS fornecedor, i.quantidade
FROM item_compra i
JOIN compra v       ON v.codigo = i.cod_compra
JOIN lote l        ON l.cod_produto = i.cod_produto AND l.data_chegada = i.data_chegada
JOIN produto p     ON p.codigo = l.cod_produto
JOIN fornecedor fo ON fo.cnpj = l.cnpj_fornecedor
ORDER BY v.codigo, p.nome;
