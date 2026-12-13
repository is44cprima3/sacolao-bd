-- =====================================================================
-- Sacolão: consultas de exemplo (PostgreSQL)
-- As consultas 1 a 17 são as mesmas do site (aba Consultas).
-- No site, os valores fixos viram parâmetros (%s) do driver.
-- Para treinar: psql -d sacolao, depois cole UMA consulta por vez
-- (todas terminam com ponto e vírgula).
-- =====================================================================

-- 1) Estoque atual de cada produto (atributo DERIVADO).
--    O que entrou nos lotes menos o que já foi comprado.
SELECT p.codigo, p.nome, p.variedade,
       COALESCE((SELECT SUM(l.qtd_recebida) FROM lote l
                 WHERE l.cod_produto = p.codigo), 0)
     - COALESCE((SELECT SUM(i.quantidade) FROM item_compra i
                 WHERE i.cod_produto = p.codigo), 0) AS qtd_estoque
FROM produto p
ORDER BY p.nome, p.variedade;

-- 2) Quanto sobrou de cada lote.
SELECT p.nome, p.variedade, l.data_chegada, l.data_validade,
       l.qtd_recebida - COALESCE(SUM(i.quantidade), 0) AS qtd_restante
FROM lote l
JOIN produto p ON p.codigo = l.cod_produto
LEFT JOIN item_compra i ON i.cod_produto  = l.cod_produto
                       AND i.data_chegada = l.data_chegada
GROUP BY p.nome, p.variedade, l.cod_produto, l.data_chegada, l.data_validade, l.qtd_recebida
ORDER BY l.data_validade;

-- 3) Lotes que vencem nos próximos 3 dias e ainda têm mercadoria.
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

-- 4) Produtos que nunca foram comprados.
SELECT p.codigo, p.nome, p.variedade
FROM produto p
WHERE NOT EXISTS (SELECT 1 FROM item_compra i WHERE i.cod_produto = p.codigo)
ORDER BY p.nome;

-- 5) Faturamento de cada produto (quantidade x preço do momento da compra).
SELECT p.nome, p.variedade,
       ROUND(SUM(i.quantidade * i.preco_unitario), 2) AS faturamento
FROM item_compra i
JOIN produto p ON p.codigo = i.cod_produto
GROUP BY p.codigo, p.nome, p.variedade
ORDER BY faturamento DESC;

-- 6) O que um cliente comprou, item por item (troque o CPF para outro cliente).
SELECT c.codigo AS compra, to_char(c.data_hora, 'DD/MM/YYYY HH24:MI') AS data_hora,
       p.nome AS produto, p.variedade, i.quantidade, p.unidade_venda AS unidade,
       i.preco_unitario, ROUND(i.quantidade * i.preco_unitario, 2) AS subtotal
FROM compra c
JOIN item_compra i ON i.cod_compra = c.codigo
JOIN produto p     ON p.codigo = i.cod_produto
WHERE c.cpf_cliente = '12345678901'
ORDER BY c.data_hora, c.codigo, p.nome;

-- 7) Buscar produto pelo nome ou por um nome alternativo (troque aipim).
SELECT DISTINCT p.codigo, p.nome, p.variedade, p.preco_atual
FROM produto p
LEFT JOIN produto_nome_alternativo a ON a.cod_produto = p.codigo
WHERE p.nome ILIKE '%aipim%' OR a.nome_alternativo ILIKE '%aipim%'
ORDER BY p.nome;

-- 8) Itens comprados e o fornecedor de cada um (item -> lote -> fornecedor).
SELECT v.codigo AS compra, p.nome AS produto, p.variedade,
       fo.nome AS fornecedor, i.quantidade
FROM item_compra i
JOIN compra v      ON v.codigo = i.cod_compra
JOIN lote l        ON l.cod_produto = i.cod_produto AND l.data_chegada = i.data_chegada
JOIN produto p     ON p.codigo = l.cod_produto
JOIN fornecedor fo ON fo.cnpj = l.cnpj_fornecedor
ORDER BY v.codigo, p.nome;

-- 9) Produtos mais caros que o preço médio (subconsulta com AVG).
SELECT nome, variedade, preco_atual
FROM produto
WHERE preco_atual > (SELECT AVG(preco_atual) FROM produto)
ORDER BY preco_atual DESC;

-- 10) Compras sem cliente cadastrado (IS NULL).
SELECT c.codigo, to_char(c.data_hora, 'DD/MM/YYYY HH24:MI') AS data_hora,
       c.forma_pagamento,
       ROUND(SUM(i.quantidade * i.preco_unitario), 2) AS valor_total
FROM compra c
JOIN item_compra i ON i.cod_compra = c.codigo
WHERE c.cpf_cliente IS NULL
GROUP BY c.codigo, c.data_hora, c.forma_pagamento
ORDER BY c.data_hora;

-- 11) Quantas compras e quanto foi pago em cada forma de pagamento.
SELECT c.forma_pagamento,
       COUNT(DISTINCT c.codigo) AS qtd_compras,
       ROUND(SUM(i.quantidade * i.preco_unitario), 2) AS valor_total
FROM compra c
JOIN item_compra i ON i.cod_compra = c.codigo
GROUP BY c.forma_pagamento
ORDER BY valor_total DESC;

-- 12) Os 5 produtos mais comprados (em quantidade).
SELECT p.nome, p.variedade, SUM(i.quantidade) AS quantidade_comprada
FROM item_compra i
JOIN produto p ON p.codigo = i.cod_produto
GROUP BY p.codigo, p.nome, p.variedade
ORDER BY quantidade_comprada DESC
LIMIT 5;

-- 13) Clientes que mais gastaram.
SELECT cl.nome,
       COUNT(DISTINCT c.codigo) AS qtd_compras,
       ROUND(SUM(i.quantidade * i.preco_unitario), 2) AS total_gasto
FROM cliente cl
JOIN compra c      ON c.cpf_cliente = cl.cpf
JOIN item_compra i ON i.cod_compra = c.codigo
GROUP BY cl.cpf, cl.nome
ORDER BY total_gasto DESC;

-- 14) Fornecedores e quantos lotes cada um entregou (LEFT JOIN mostra até quem tem 0).
SELECT fo.nome, fo.cidade, COUNT(l.cod_produto) AS qtd_lotes
FROM fornecedor fo
LEFT JOIN lote l ON l.cnpj_fornecedor = fo.cnpj
GROUP BY fo.cnpj, fo.nome, fo.cidade
ORDER BY qtd_lotes DESC;

-- 15) Produtos com estoque abaixo de 30 (filtra um valor calculado).
SELECT e.codigo, e.nome, e.variedade, e.qtd_estoque
FROM (SELECT p.codigo, p.nome, p.variedade,
             COALESCE((SELECT SUM(l.qtd_recebida) FROM lote l
                       WHERE l.cod_produto = p.codigo), 0)
           - COALESCE((SELECT SUM(i.quantidade) FROM item_compra i
                       WHERE i.cod_produto = p.codigo), 0) AS qtd_estoque
      FROM produto p) AS e
WHERE e.qtd_estoque < 30
ORDER BY e.qtd_estoque;

-- 16) Lotes e quanto resta de um produto (troque só o nome: banana, tomate, alface...).
SELECT p.nome, p.variedade, l.data_chegada, l.data_validade, l.qtd_recebida,
       l.qtd_recebida - COALESCE(SUM(i.quantidade), 0) AS qtd_restante,
       fo.nome AS fornecedor
FROM lote l
JOIN produto p     ON p.codigo = l.cod_produto
JOIN fornecedor fo ON fo.cnpj  = l.cnpj_fornecedor
LEFT JOIN item_compra i ON i.cod_produto  = l.cod_produto
                       AND i.data_chegada = l.data_chegada
WHERE p.nome ILIKE '%banana%'
GROUP BY p.nome, p.variedade, l.cod_produto, l.data_chegada,
         l.data_validade, l.qtd_recebida, fo.nome
ORDER BY l.data_chegada;

-- 17) Quem comprou um produto (troque só o nome).
SELECT c.codigo AS compra, to_char(c.data_hora, 'DD/MM/YYYY HH24:MI') AS data_hora,
       COALESCE(cl.nome, '(sem cadastro)') AS cliente,
       p.nome AS produto, p.variedade, i.quantidade, i.preco_unitario
FROM item_compra i
JOIN compra c  ON c.codigo = i.cod_compra
JOIN produto p ON p.codigo = i.cod_produto
LEFT JOIN cliente cl ON cl.cpf = c.cpf_cliente
WHERE p.nome ILIKE '%banana%'
ORDER BY c.data_hora, c.codigo;

-- =====================================================================
-- TREINO NO PSQL: consultas curtas em que só muda o nome do produto
-- (troque 'Banana' por Tomate, Laranja, Alface, Mandioca, Cebola...)
-- =====================================================================

-- A) Dados do produto
SELECT * FROM produto WHERE nome = 'Banana';

-- B) Busca parcial, sem se importar com maiúsculas e minúsculas
SELECT nome, variedade, preco_atual FROM produto WHERE nome ILIKE '%lar%';

-- C) Estoque de um produto
SELECT p.nome,
       COALESCE((SELECT SUM(l.qtd_recebida) FROM lote l WHERE l.cod_produto = p.codigo), 0)
     - COALESCE((SELECT SUM(i.quantidade) FROM item_compra i WHERE i.cod_produto = p.codigo), 0) AS qtd_estoque
FROM produto p
WHERE p.nome = 'Banana';

-- D) Faturamento de um produto
SELECT p.nome, ROUND(SUM(i.quantidade * i.preco_unitario), 2) AS faturamento
FROM item_compra i
JOIN produto p ON p.codigo = i.cod_produto
WHERE p.nome = 'Banana'
GROUP BY p.nome;

-- E) Nomes alternativos de um produto
SELECT a.nome_alternativo
FROM produto_nome_alternativo a
JOIN produto p ON p.codigo = a.cod_produto
WHERE p.nome = 'Mandioca';

-- F) Preço de um produto e de todos os que custam mais que ele
SELECT nome, variedade, preco_atual
FROM produto
WHERE preco_atual >= (SELECT preco_atual FROM produto WHERE nome = 'Banana')
ORDER BY preco_atual;
