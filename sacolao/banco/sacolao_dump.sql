--
-- PostgreSQL database dump
--

\restrict QEZv6q0C5vYg5eZwuMOtVWg2eBXevQ9eFXsCVYBbCz4yq4JaQx9coRqMsJX9ZlV

-- Dumped from database version 15.20 (Debian 15.20-0+deb12u1)
-- Dumped by pg_dump version 15.20 (Debian 15.20-0+deb12u1)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: cliente; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.cliente (
    cpf character(11) NOT NULL,
    nome character varying(100) NOT NULL,
    telefone character varying(15)
);


--
-- Name: compra; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.compra (
    codigo integer NOT NULL,
    data_hora timestamp without time zone DEFAULT now() NOT NULL,
    forma_pagamento character varying(20) NOT NULL,
    cpf_cliente character(11),
    CONSTRAINT compra_forma_pagamento_check CHECK (((forma_pagamento)::text = ANY ((ARRAY['dinheiro'::character varying, 'pix'::character varying, 'credito'::character varying, 'debito'::character varying])::text[])))
);


--
-- Name: compra_codigo_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.compra_codigo_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: compra_codigo_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.compra_codigo_seq OWNED BY public.compra.codigo;


--
-- Name: fornecedor; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.fornecedor (
    cnpj character(14) NOT NULL,
    nome character varying(100) NOT NULL,
    telefone character varying(15),
    cidade character varying(60)
);


--
-- Name: item_compra; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.item_compra (
    cod_compra integer NOT NULL,
    cod_produto integer NOT NULL,
    data_chegada date NOT NULL,
    quantidade numeric(8,2) NOT NULL,
    preco_unitario numeric(8,2) NOT NULL,
    CONSTRAINT item_compra_preco_unitario_check CHECK ((preco_unitario >= (0)::numeric)),
    CONSTRAINT item_compra_quantidade_check CHECK ((quantidade > (0)::numeric))
);


--
-- Name: lote; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.lote (
    cod_produto integer NOT NULL,
    data_chegada date NOT NULL,
    qtd_recebida numeric(8,2) NOT NULL,
    data_validade date NOT NULL,
    cnpj_fornecedor character(14) NOT NULL,
    CONSTRAINT lote_check CHECK ((data_validade >= data_chegada)),
    CONSTRAINT lote_qtd_recebida_check CHECK ((qtd_recebida > (0)::numeric))
);


--
-- Name: produto; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.produto (
    codigo integer NOT NULL,
    nome character varying(80) NOT NULL,
    variedade character varying(40),
    unidade_venda character varying(10) NOT NULL,
    preco_atual numeric(8,2) NOT NULL,
    CONSTRAINT produto_preco_atual_check CHECK ((preco_atual >= (0)::numeric)),
    CONSTRAINT produto_unidade_venda_check CHECK (((unidade_venda)::text = ANY ((ARRAY['kg'::character varying, 'maco'::character varying, 'unidade'::character varying])::text[])))
);


--
-- Name: produto_codigo_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.produto_codigo_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: produto_codigo_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.produto_codigo_seq OWNED BY public.produto.codigo;


--
-- Name: produto_nome_alternativo; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.produto_nome_alternativo (
    cod_produto integer NOT NULL,
    nome_alternativo character varying(60) NOT NULL
);


--
-- Name: compra codigo; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.compra ALTER COLUMN codigo SET DEFAULT nextval('public.compra_codigo_seq'::regclass);


--
-- Name: produto codigo; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.produto ALTER COLUMN codigo SET DEFAULT nextval('public.produto_codigo_seq'::regclass);


--
-- Data for Name: cliente; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.cliente (cpf, nome, telefone) FROM stdin;
12345678901	Maria Souza	33999990001
23456789012	João Pereira	33999990002
34567890123	Ana Lima	33999990003
45678901234	Carlos Mendes	33999990004
\.


--
-- Data for Name: compra; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.compra (codigo, data_hora, forma_pagamento, cpf_cliente) FROM stdin;
1	2026-12-07 09:30:00	pix	12345678901
2	2026-12-07 10:15:00	dinheiro	\N
3	2026-12-08 08:50:00	credito	23456789012
4	2026-12-08 11:20:00	debito	\N
5	2026-12-08 16:40:00	pix	34567890123
6	2026-12-09 09:05:00	dinheiro	12345678901
7	2026-12-09 10:30:00	pix	\N
8	2026-12-09 11:45:00	credito	45678901234
\.


--
-- Data for Name: fornecedor; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.fornecedor (cnpj, nome, telefone, cidade) FROM stdin;
12345678000190	Horta Boa Vista	3133330001	Belo Horizonte
98765432000110	Frutas do Vale	3133330002	Ipatinga
45678912000155	Verde Folha Produtos	3333330003	Caratinga
\.


--
-- Data for Name: item_compra; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.item_compra (cod_compra, cod_produto, data_chegada, quantidade, preco_unitario) FROM stdin;
1	1	2026-12-03	3.50	6.90
1	6	2026-12-08	2.00	3.50
1	9	2026-12-01	1.20	5.00
2	2	2026-12-02	5.00	4.50
2	11	2026-12-05	2.00	7.90
3	4	2026-12-04	2.50	8.90
3	5	2026-12-08	2.00	9.00
3	13	2026-12-08	2.00	3.20
4	1	2026-12-03	4.00	6.90
5	8	2026-12-07	3.00	6.50
5	7	2026-12-06	2.00	3.00
5	10	2026-12-01	3.00	5.50
5	14	2026-12-07	2.00	7.50
6	1	2026-12-07	2.00	6.90
6	3	2026-12-05	1.50	5.90
6	17	2026-12-06	1.50	4.80
7	6	2026-12-08	3.00	3.50
7	11	2026-12-05	1.80	7.90
7	18	2026-12-07	2.00	5.60
8	2	2026-12-02	6.00	4.50
8	9	2026-12-01	2.00	5.00
8	10	2026-12-01	2.50	5.50
\.


--
-- Data for Name: lote; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.lote (cod_produto, data_chegada, qtd_recebida, data_validade, cnpj_fornecedor) FROM stdin;
1	2026-12-03	80.00	2026-12-11	98765432000110
1	2026-12-07	60.00	2026-12-15	98765432000110
2	2026-12-02	100.00	2026-12-23	98765432000110
3	2026-12-05	40.00	2026-12-21	98765432000110
4	2026-12-04	70.00	2026-12-28	98765432000110
5	2026-12-08	30.00	2026-12-13	45678912000155
6	2026-12-08	50.00	2026-12-12	45678912000155
7	2026-12-06	40.00	2026-12-11	45678912000155
8	2026-12-07	35.00	2026-12-12	45678912000155
9	2026-12-01	90.00	2026-12-24	12345678000190
10	2026-12-01	120.00	2027-01-12	12345678000190
11	2026-12-05	60.00	2026-12-17	12345678000190
12	2026-11-28	100.00	2027-02-02	12345678000190
13	2026-12-08	40.00	2026-12-12	45678912000155
14	2026-12-07	25.00	2026-12-14	45678912000155
15	2026-12-06	30.00	2026-12-12	45678912000155
16	2026-12-06	30.00	2026-12-13	45678912000155
17	2026-12-06	60.00	2026-12-18	12345678000190
18	2026-12-07	50.00	2026-12-19	98765432000110
\.


--
-- Data for Name: produto; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.produto (codigo, nome, variedade, unidade_venda, preco_atual) FROM stdin;
1	Banana	prata	kg	6.90
2	Laranja	pera	kg	4.50
3	Limão	taiti	kg	5.90
4	Maçã	gala	kg	8.90
5	Morango	\N	unidade	9.00
6	Alface	crespa	maco	3.50
7	Couve	manteiga	maco	3.00
8	Brócolis	ninja	maco	6.50
9	Cenoura	\N	kg	5.00
10	Batata	inglesa	kg	5.50
11	Tomate	italiano	kg	7.90
12	Cebola	branca	kg	4.90
13	Rúcula	\N	maco	3.20
14	Couve-flor	\N	unidade	7.50
15	Acelga	\N	maco	3.80
16	Salsão	\N	maco	4.20
17	Mandioca	\N	kg	4.80
18	Tangerina	ponkan	kg	5.60
\.


--
-- Data for Name: produto_nome_alternativo; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.produto_nome_alternativo (cod_produto, nome_alternativo) FROM stdin;
3	limão-tahiti
10	batatinha
13	arugula
16	aipo
17	aipim
17	macaxeira
18	mexerica
18	bergamota
\.


--
-- Name: compra_codigo_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.compra_codigo_seq', 8, true);


--
-- Name: produto_codigo_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.produto_codigo_seq', 18, true);


--
-- Name: cliente cliente_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cliente
    ADD CONSTRAINT cliente_pkey PRIMARY KEY (cpf);


--
-- Name: compra compra_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.compra
    ADD CONSTRAINT compra_pkey PRIMARY KEY (codigo);


--
-- Name: fornecedor fornecedor_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.fornecedor
    ADD CONSTRAINT fornecedor_pkey PRIMARY KEY (cnpj);


--
-- Name: item_compra item_compra_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.item_compra
    ADD CONSTRAINT item_compra_pkey PRIMARY KEY (cod_compra, cod_produto, data_chegada);


--
-- Name: lote lote_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lote
    ADD CONSTRAINT lote_pkey PRIMARY KEY (cod_produto, data_chegada);


--
-- Name: produto_nome_alternativo produto_nome_alternativo_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.produto_nome_alternativo
    ADD CONSTRAINT produto_nome_alternativo_pkey PRIMARY KEY (cod_produto, nome_alternativo);


--
-- Name: produto produto_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.produto
    ADD CONSTRAINT produto_pkey PRIMARY KEY (codigo);


--
-- Name: compra compra_cpf_cliente_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.compra
    ADD CONSTRAINT compra_cpf_cliente_fkey FOREIGN KEY (cpf_cliente) REFERENCES public.cliente(cpf);


--
-- Name: item_compra item_compra_cod_compra_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.item_compra
    ADD CONSTRAINT item_compra_cod_compra_fkey FOREIGN KEY (cod_compra) REFERENCES public.compra(codigo);


--
-- Name: item_compra item_compra_cod_produto_data_chegada_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.item_compra
    ADD CONSTRAINT item_compra_cod_produto_data_chegada_fkey FOREIGN KEY (cod_produto, data_chegada) REFERENCES public.lote(cod_produto, data_chegada);


--
-- Name: lote lote_cnpj_fornecedor_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lote
    ADD CONSTRAINT lote_cnpj_fornecedor_fkey FOREIGN KEY (cnpj_fornecedor) REFERENCES public.fornecedor(cnpj);


--
-- Name: lote lote_cod_produto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.lote
    ADD CONSTRAINT lote_cod_produto_fkey FOREIGN KEY (cod_produto) REFERENCES public.produto(codigo);


--
-- Name: produto_nome_alternativo produto_nome_alternativo_cod_produto_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.produto_nome_alternativo
    ADD CONSTRAINT produto_nome_alternativo_cod_produto_fkey FOREIGN KEY (cod_produto) REFERENCES public.produto(codigo) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--

\unrestrict QEZv6q0C5vYg5eZwuMOtVWg2eBXevQ9eFXsCVYBbCz4yq4JaQx9coRqMsJX9ZlV

