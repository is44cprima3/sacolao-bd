-- =====================================================================
-- Sacolão: dados de exemplo (PostgreSQL)
-- Etapa 4 - parte 2: rode DEPOIS de sacolao_criar.sql
-- As datas são relativas a CURRENT_DATE: assim os lotes sempre aparecem
-- como recentes e a consulta de vencimento sempre tem resultado.
-- =====================================================================

-- CLIENTES --------------------------------------------------------------
INSERT INTO cliente (cpf, nome, telefone) VALUES
    ('12345678901', 'Maria Souza',   '33999990001'),
    ('23456789012', 'João Pereira',  '33999990002'),
    ('34567890123', 'Ana Lima',      '33999990003'),
    ('45678901234', 'Carlos Mendes', '33999990004');

-- FORNECEDORES ----------------------------------------------------------
INSERT INTO fornecedor (cnpj, nome, telefone, cidade) VALUES
    ('12345678000190', 'Horta Boa Vista',       '3133330001', 'Belo Horizonte'),
    ('98765432000110', 'Frutas do Vale',        '3133330002', 'Ipatinga'),
    ('45678912000155', 'Verde Folha Produtos',  '3333330003', 'Caratinga');

-- PRODUTOS (nome + variedade opcional) ----------------------------------
INSERT INTO produto (codigo, nome, variedade, unidade_venda, preco_atual) VALUES
    ( 1, 'Banana',      'prata',    'kg',      6.90),
    ( 2, 'Laranja',     'pera',     'kg',      4.50),
    ( 3, 'Limão',       'taiti',    'kg',      5.90),
    ( 4, 'Maçã',        'gala',     'kg',      8.90),
    ( 5, 'Morango',      NULL,      'unidade', 9.00),
    ( 6, 'Alface',      'crespa',   'maco',    3.50),
    ( 7, 'Couve',       'manteiga', 'maco',    3.00),
    ( 8, 'Brócolis',    'ninja',    'maco',    6.50),
    ( 9, 'Cenoura',      NULL,      'kg',      5.00),
    (10, 'Batata',      'inglesa',  'kg',      5.50),
    (11, 'Tomate',      'italiano', 'kg',      7.90),
    (12, 'Cebola',      'branca',   'kg',      4.90),
    (13, 'Rúcula',       NULL,      'maco',    3.20),
    (14, 'Couve-flor',   NULL,      'unidade', 7.50),
    (15, 'Acelga',       NULL,      'maco',    3.80),
    (16, 'Salsão',       NULL,      'maco',    4.20),
    (17, 'Mandioca',     NULL,      'kg',      4.80),
    (18, 'Tangerina',   'ponkan',   'kg',      5.60);

-- Ajusta a sequência do SERIAL, pois inserimos os códigos manualmente
SELECT setval(pg_get_serial_sequence('produto', 'codigo'),
              (SELECT MAX(codigo) FROM produto));

-- NOMES ALTERNATIVOS ----------------------------------------------------
INSERT INTO produto_nome_alternativo (cod_produto, nome_alternativo) VALUES
    ( 3, 'limão-tahiti'),
    (10, 'batatinha'),
    (13, 'arugula'),
    (16, 'aipo'),
    (17, 'aipim'),
    (17, 'macaxeira'),
    (18, 'mexerica'),
    (18, 'bergamota');

-- LOTES -----------------------------------------------------------------
INSERT INTO lote (cod_produto, data_chegada, qtd_recebida, data_validade, cnpj_fornecedor) VALUES
    ( 1, CURRENT_DATE - 7,  80, CURRENT_DATE + 1, '98765432000110'),
    ( 1, CURRENT_DATE - 3,  60, CURRENT_DATE + 5, '98765432000110'),
    ( 2, CURRENT_DATE - 8, 100, CURRENT_DATE + 13, '98765432000110'),
    ( 3, CURRENT_DATE - 5,  40, CURRENT_DATE + 11, '98765432000110'),
    ( 4, CURRENT_DATE - 6,  70, CURRENT_DATE + 18, '98765432000110'),
    ( 5, CURRENT_DATE - 2,  30, CURRENT_DATE + 3, '45678912000155'),
    ( 6, CURRENT_DATE - 2,  50, CURRENT_DATE + 2, '45678912000155'),
    ( 7, CURRENT_DATE - 4,  40, CURRENT_DATE + 1, '45678912000155'),
    ( 8, CURRENT_DATE - 3,  35, CURRENT_DATE + 2, '45678912000155'),
    ( 9, CURRENT_DATE - 9,  90, CURRENT_DATE + 14, '12345678000190'),
    (10, CURRENT_DATE - 9, 120, CURRENT_DATE + 33, '12345678000190'),
    (11, CURRENT_DATE - 5,  60, CURRENT_DATE + 7, '12345678000190'),
    (12, CURRENT_DATE - 12, 100, CURRENT_DATE + 54, '12345678000190'),
    (13, CURRENT_DATE - 2,  40, CURRENT_DATE + 2, '45678912000155'),
    (14, CURRENT_DATE - 3,  25, CURRENT_DATE + 4, '45678912000155'),
    (15, CURRENT_DATE - 4,  30, CURRENT_DATE + 2, '45678912000155'),
    (16, CURRENT_DATE - 4,  30, CURRENT_DATE + 3, '45678912000155'),
    (17, CURRENT_DATE - 4,  60, CURRENT_DATE + 8, '12345678000190'),
    (18, CURRENT_DATE - 3,  50, CURRENT_DATE + 9, '98765432000110');

-- COMPRAS (a 2, a 4 e a 7 não têm cliente cadastrado) --------------------
INSERT INTO compra (codigo, data_hora, forma_pagamento, cpf_cliente) VALUES
    (1, (CURRENT_DATE - 3) + TIME '09:30', 'pix',      '12345678901'),
    (2, (CURRENT_DATE - 3) + TIME '10:15', 'dinheiro', NULL),
    (3, (CURRENT_DATE - 2) + TIME '08:50', 'credito',  '23456789012'),
    (4, (CURRENT_DATE - 2) + TIME '11:20', 'debito',   NULL),
    (5, (CURRENT_DATE - 2) + TIME '16:40', 'pix',      '34567890123'),
    (6, (CURRENT_DATE - 1) + TIME '09:05', 'dinheiro', '12345678901'),
    (7, (CURRENT_DATE - 1) + TIME '10:30', 'pix',      NULL),
    (8, (CURRENT_DATE - 1) + TIME '11:45', 'credito',  '45678901234');

SELECT setval(pg_get_serial_sequence('compra', 'codigo'),
              (SELECT MAX(codigo) FROM compra));

-- ITENS DAS COMPRAS (cada item aponta para o lote de onde saiu) ----------
INSERT INTO item_compra (cod_compra, cod_produto, data_chegada, quantidade, preco_unitario) VALUES
    (1,  1, CURRENT_DATE - 7, 3.5, 6.90),
    (1,  6, CURRENT_DATE - 2, 2.0, 3.50),
    (1,  9, CURRENT_DATE - 9, 1.2, 5.00),
    (2,  2, CURRENT_DATE - 8, 5.0, 4.50),
    (2, 11, CURRENT_DATE - 5, 2.0, 7.90),
    (3,  4, CURRENT_DATE - 6, 2.5, 8.90),
    (3,  5, CURRENT_DATE - 2, 2.0, 9.00),
    (3, 13, CURRENT_DATE - 2, 2.0, 3.20),
    (4,  1, CURRENT_DATE - 7, 4.0, 6.90),
    (5,  8, CURRENT_DATE - 3, 3.0, 6.50),
    (5,  7, CURRENT_DATE - 4, 2.0, 3.00),
    (5, 10, CURRENT_DATE - 9, 3.0, 5.50),
    (5, 14, CURRENT_DATE - 3, 2.0, 7.50),
    (6,  1, CURRENT_DATE - 3, 2.0, 6.90),
    (6,  3, CURRENT_DATE - 5, 1.5, 5.90),
    (6, 17, CURRENT_DATE - 4, 1.5, 4.80),
    (7,  6, CURRENT_DATE - 2, 3.0, 3.50),
    (7, 11, CURRENT_DATE - 5, 1.8, 7.90),
    (7, 18, CURRENT_DATE - 3, 2.0, 5.60),
    (8,  2, CURRENT_DATE - 8, 6.0, 4.50),
    (8,  9, CURRENT_DATE - 9, 2.0, 5.00),
    (8, 10, CURRENT_DATE - 9, 2.5, 5.50);
