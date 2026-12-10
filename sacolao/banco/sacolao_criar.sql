-- =====================================================================
-- Sacolão: criação das tabelas (PostgreSQL)
-- Etapa 4 - parte 1: esquema relacional mapeado do diagrama ER
-- =====================================================================

-- Remove tabelas da versão anterior (venda/item_venda), se existirem
DROP TABLE IF EXISTS item_venda, venda CASCADE;

-- Recria tudo do zero (útil para testar várias vezes).
-- fruta, verdura e legume são da versão antiga do modelo; ficam na lista
-- só para limpar um banco criado antes.
DROP TABLE IF EXISTS item_compra, lote, legume, verdura, fruta,
                     produto_nome_alternativo, produto, fornecedor,
                     compra, cliente CASCADE;

-- ---------------------------------------------------------------------
-- CLIENTE (cadastro opcional)
-- ---------------------------------------------------------------------
CREATE TABLE cliente (
    cpf       CHAR(11)     PRIMARY KEY,
    nome      VARCHAR(100) NOT NULL,
    telefone  VARCHAR(15)
);

-- ---------------------------------------------------------------------
-- COMPRA
-- Relacionamento REALIZA (1:N): cpf_cliente pode ser nulo, pois uma
-- compra pode não ter cliente cadastrado.
-- O valor total é DERIVADO (soma dos itens), por isso não é coluna.
-- ---------------------------------------------------------------------
CREATE TABLE compra (
    codigo           SERIAL       PRIMARY KEY,
    data_hora        TIMESTAMP    NOT NULL DEFAULT NOW(),
    forma_pagamento  VARCHAR(20)  NOT NULL
                     CHECK (forma_pagamento IN ('dinheiro', 'pix', 'credito', 'debito')),
    cpf_cliente      CHAR(11)     REFERENCES cliente (cpf)
);

-- ---------------------------------------------------------------------
-- FORNECEDOR
-- ---------------------------------------------------------------------
CREATE TABLE fornecedor (
    cnpj      CHAR(14)     PRIMARY KEY,
    nome      VARCHAR(100) NOT NULL,
    telefone  VARCHAR(15),
    cidade    VARCHAR(60)
);

-- ---------------------------------------------------------------------
-- PRODUTO
-- variedade é opcional (ex.: banana + prata).
-- A quantidade em estoque é DERIVADA, por isso não é coluna.
-- ---------------------------------------------------------------------
CREATE TABLE produto (
    codigo         SERIAL        PRIMARY KEY,
    nome           VARCHAR(80)   NOT NULL,
    variedade      VARCHAR(40),
    unidade_venda  VARCHAR(10)   NOT NULL
                   CHECK (unidade_venda IN ('kg', 'maco', 'unidade')),
    preco_atual    NUMERIC(8,2)  NOT NULL CHECK (preco_atual >= 0)
);

-- ---------------------------------------------------------------------
-- NOMES ALTERNATIVOS (atributo multivalorado de produto)
-- ex.: mandioca, aipim, macaxeira
-- ---------------------------------------------------------------------
CREATE TABLE produto_nome_alternativo (
    cod_produto       INTEGER      NOT NULL
                      REFERENCES produto (codigo) ON DELETE CASCADE,
    nome_alternativo  VARCHAR(60)  NOT NULL,
    PRIMARY KEY (cod_produto, nome_alternativo)
);

-- ---------------------------------------------------------------------
-- LOTE (entidade fraca de produto)
-- PK composta: produto + data de chegada
-- Relacionamento ENTREGA (1:N): cnpj_fornecedor é obrigatório.
-- ---------------------------------------------------------------------
CREATE TABLE lote (
    cod_produto      INTEGER       NOT NULL REFERENCES produto (codigo),
    data_chegada     DATE          NOT NULL,
    qtd_recebida     NUMERIC(8,2)  NOT NULL CHECK (qtd_recebida > 0),
    data_validade    DATE          NOT NULL,
    cnpj_fornecedor  CHAR(14)      NOT NULL REFERENCES fornecedor (cnpj),
    PRIMARY KEY (cod_produto, data_chegada),
    CHECK (data_validade >= data_chegada)
);

-- ---------------------------------------------------------------------
-- ITEM_COMPRA (N:M entre compra e lote)
-- A FK composta (cod_produto, data_chegada) aponta para a PK inteira
-- de lote.
-- ---------------------------------------------------------------------
CREATE TABLE item_compra (
    cod_compra       INTEGER       NOT NULL REFERENCES compra (codigo),
    cod_produto     INTEGER       NOT NULL,
    data_chegada    DATE          NOT NULL,
    quantidade      NUMERIC(8,2)  NOT NULL CHECK (quantidade > 0),
    preco_unitario  NUMERIC(8,2)  NOT NULL CHECK (preco_unitario >= 0),
    PRIMARY KEY (cod_compra, cod_produto, data_chegada),
    FOREIGN KEY (cod_produto, data_chegada)
        REFERENCES lote (cod_produto, data_chegada)
);
