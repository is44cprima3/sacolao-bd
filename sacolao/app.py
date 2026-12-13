"""Sistema do Sacolão - interface web (Flask + psycopg2).

Todo o SQL deste arquivo é escrito à mão. O psycopg2 é usado apenas como
driver de conexão com o PostgreSQL (sem ORM).
"""
import os
import re
from datetime import date, datetime
from decimal import Decimal, InvalidOperation

import psycopg2
import psycopg2.extras
from flask import Flask, flash, redirect, render_template, request, url_for

app = Flask(__name__)
app.secret_key = "sacolao-trabalho-bd"


def conectar():
    # O driver lê automaticamente as variáveis PGHOST, PGPORT, PGUSER e PGPASSWORD.
    # Sem elas, conecta pelo socket local com o usuário do sistema (uso sem Docker).
    return psycopg2.connect(dbname=os.environ.get("PGDATABASE", "sacolao"))


def consultar(sql, params=None):
    """Executa um SELECT e devolve a lista de linhas (dicionários)."""
    conn = conectar()
    try:
        with conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor) as cur:
            cur.execute(sql, params)
            return cur.fetchall()
    finally:
        conn.close()


def transacao(operacao):
    """Roda operacao(cur) dentro de uma transação: commit se der certo,
    rollback se qualquer comando falhar."""
    conn = conectar()
    try:
        with conn, conn.cursor() as cur:
            return operacao(cur)
    finally:
        conn.close()


def fmt(valor):
    """Mostra números e datas no formato brasileiro (6,90 e 25/12/2026)."""
    if valor is None:
        return ""
    if isinstance(valor, Decimal):
        return f"{valor:,.2f}".replace(",", "X").replace(".", ",").replace("X", ".")
    if isinstance(valor, datetime):
        return valor.strftime("%d/%m/%Y %H:%M")
    if isinstance(valor, date):
        return valor.strftime("%d/%m/%Y")
    return valor


app.jinja_env.filters["fmt"] = fmt


def so_digitos(texto):
    return re.sub(r"\D", "", texto or "")


# ----------------------------------------------------------------------
# SQL usado pelas telas
# ----------------------------------------------------------------------
SQL_PRODUTOS = """
SELECT p.codigo, p.nome, p.variedade, p.unidade_venda, p.preco_atual,
       (SELECT string_agg(a.nome_alternativo, ', ' ORDER BY a.nome_alternativo)
        FROM produto_nome_alternativo a
        WHERE a.cod_produto = p.codigo) AS nomes_alternativos,
       COALESCE((SELECT SUM(l.qtd_recebida) FROM lote l
                 WHERE l.cod_produto = p.codigo), 0)
     - COALESCE((SELECT SUM(i.quantidade) FROM item_compra i
                 WHERE i.cod_produto = p.codigo), 0) AS qtd_estoque
FROM produto p
ORDER BY p.nome, p.variedade
"""

SQL_INSERIR_PRODUTO = """
INSERT INTO produto (nome, variedade, unidade_venda, preco_atual)
VALUES (%s, %s, %s, %s) RETURNING codigo
"""

SQL_INSERIR_NOME_ALT = """
INSERT INTO produto_nome_alternativo (cod_produto, nome_alternativo) VALUES (%s, %s)
"""

SQL_LISTA_PRODUTOS = "SELECT codigo, nome, variedade FROM produto ORDER BY nome, variedade"

SQL_LOTES = """
SELECT l.cod_produto, p.nome, p.variedade, p.unidade_venda, l.data_chegada,
       l.data_validade, l.qtd_recebida,
       l.qtd_recebida - COALESCE(SUM(i.quantidade), 0) AS qtd_restante,
       fo.nome AS fornecedor
FROM lote l
JOIN produto p     ON p.codigo = l.cod_produto
JOIN fornecedor fo ON fo.cnpj  = l.cnpj_fornecedor
LEFT JOIN item_compra i ON i.cod_produto  = l.cod_produto
                      AND i.data_chegada = l.data_chegada
GROUP BY l.cod_produto, p.nome, p.variedade, p.unidade_venda, l.data_chegada,
         l.data_validade, l.qtd_recebida, fo.nome
ORDER BY l.data_validade
"""

SQL_INSERIR_LOTE = """
INSERT INTO lote (cod_produto, data_chegada, qtd_recebida, data_validade, cnpj_fornecedor)
VALUES (%s, %s, %s, %s, %s)
"""

# valor_total é DERIVADO: soma de quantidade * preço dos itens da compra.
SQL_COMPRAS = """
SELECT v.codigo,
       to_char(v.data_hora, 'DD/MM/YYYY HH24:MI') AS data_hora,
       v.forma_pagamento,
       COALESCE(c.nome, '(sem cadastro)') AS cliente,
       ROUND(SUM(i.quantidade * i.preco_unitario), 2) AS valor_total
FROM compra v
LEFT JOIN cliente c ON c.cpf = v.cpf_cliente
JOIN item_compra i   ON i.cod_compra = v.codigo
GROUP BY v.codigo, v.data_hora, v.forma_pagamento, c.nome
ORDER BY v.data_hora DESC
"""

SQL_INSERIR_COMPRA = """
INSERT INTO compra (forma_pagamento, cpf_cliente) VALUES (%s, %s) RETURNING codigo
"""

SQL_RESTANTE_LOTE = """
SELECT l.qtd_recebida - COALESCE((SELECT SUM(i.quantidade) FROM item_compra i
                                  WHERE i.cod_produto  = l.cod_produto
                                    AND i.data_chegada = l.data_chegada), 0)
FROM lote l
WHERE l.cod_produto = %s AND l.data_chegada = %s
"""

# O preço do item é copiado do preço atual do produto NO MOMENTO da compra.
SQL_INSERIR_ITEM = """
INSERT INTO item_compra (cod_compra, cod_produto, data_chegada, quantidade, preco_unitario)
SELECT %s::integer, %s::integer, %s::date, %s::numeric, p.preco_atual
FROM produto p WHERE p.codigo = %s::integer
"""

SQL_CLIENTES = "SELECT cpf, nome, telefone FROM cliente ORDER BY nome"
SQL_INSERIR_CLIENTE = "INSERT INTO cliente (cpf, nome, telefone) VALUES (%s, %s, %s)"

SQL_FORNECEDORES = "SELECT cnpj, nome, telefone, cidade FROM fornecedor ORDER BY nome"
SQL_INSERIR_FORNECEDOR = """
INSERT INTO fornecedor (cnpj, nome, telefone, cidade) VALUES (%s, %s, %s, %s)
"""

# (título, SQL, tipo de filtro): tipo None = sem filtro;
# "cliente" = escolher um cliente; "busca" = digitar um texto.
CONSULTAS = {
    "1": ("Estoque atual por produto", """
        SELECT p.codigo, p.nome, p.variedade,
               COALESCE((SELECT SUM(l.qtd_recebida) FROM lote l
                         WHERE l.cod_produto = p.codigo), 0)
             - COALESCE((SELECT SUM(i.quantidade) FROM item_compra i
                         WHERE i.cod_produto = p.codigo), 0) AS qtd_estoque
        FROM produto p
        ORDER BY p.nome, p.variedade""", None),
    "2": ("Quantidade restante em cada lote", """
        SELECT p.nome, p.variedade, l.data_chegada, l.data_validade,
               l.qtd_recebida - COALESCE(SUM(i.quantidade), 0) AS qtd_restante
        FROM lote l
        JOIN produto p ON p.codigo = l.cod_produto
        LEFT JOIN item_compra i ON i.cod_produto  = l.cod_produto
                              AND i.data_chegada = l.data_chegada
        GROUP BY p.nome, p.variedade, l.cod_produto, l.data_chegada,
                 l.data_validade, l.qtd_recebida
        ORDER BY l.data_validade""", None),
    "3": ("Lotes que vencem em até 3 dias e ainda têm mercadoria", """
        SELECT p.nome, p.variedade, l.data_chegada, l.data_validade,
               l.qtd_recebida - COALESCE(SUM(i.quantidade), 0) AS qtd_restante
        FROM lote l
        JOIN produto p ON p.codigo = l.cod_produto
        LEFT JOIN item_compra i ON i.cod_produto  = l.cod_produto
                              AND i.data_chegada = l.data_chegada
        WHERE l.data_validade BETWEEN CURRENT_DATE AND CURRENT_DATE + 3
        GROUP BY p.nome, p.variedade, l.cod_produto, l.data_chegada,
                 l.data_validade, l.qtd_recebida
        HAVING l.qtd_recebida - COALESCE(SUM(i.quantidade), 0) > 0
        ORDER BY l.data_validade""", None),
    "4": ("Produtos que nunca foram vendidos", """
        SELECT p.codigo, p.nome, p.variedade
        FROM produto p
        WHERE NOT EXISTS (SELECT 1 FROM item_compra i WHERE i.cod_produto = p.codigo)
        ORDER BY p.nome""", None),
    "5": ("Faturamento por produto", """
        SELECT p.nome, p.variedade,
               ROUND(SUM(i.quantidade * i.preco_unitario), 2) AS faturamento
        FROM item_compra i
        JOIN produto p ON p.codigo = i.cod_produto
        GROUP BY p.codigo, p.nome, p.variedade
        ORDER BY faturamento DESC""", None),
    "6": ("O que um cliente comprou (itens de cada compra)", """
        SELECT c.codigo AS compra,
               to_char(c.data_hora, 'DD/MM/YYYY HH24:MI') AS data_hora,
               p.nome AS produto, p.variedade, i.quantidade,
               p.unidade_venda AS unidade, i.preco_unitario,
               ROUND(i.quantidade * i.preco_unitario, 2) AS subtotal
        FROM compra c
        JOIN item_compra i ON i.cod_compra = c.codigo
        JOIN produto p     ON p.codigo = i.cod_produto
        WHERE c.cpf_cliente = %s
        ORDER BY c.data_hora, c.codigo, p.nome""", "cliente"),
    "7": ("Buscar produto pelo nome ou nome alternativo", """
        SELECT DISTINCT p.codigo, p.nome, p.variedade, p.preco_atual
        FROM produto p
        LEFT JOIN produto_nome_alternativo a ON a.cod_produto = p.codigo
        WHERE p.nome ILIKE %s OR a.nome_alternativo ILIKE %s
        ORDER BY p.nome""", "busca"),
    "8": ("Itens vendidos e o fornecedor de cada um", """
        SELECT v.codigo AS compra, p.nome AS produto, p.variedade,
               fo.nome AS fornecedor, i.quantidade
        FROM item_compra i
        JOIN compra v       ON v.codigo = i.cod_compra
        JOIN lote l        ON l.cod_produto = i.cod_produto
                          AND l.data_chegada = i.data_chegada
        JOIN produto p     ON p.codigo = l.cod_produto
        JOIN fornecedor fo ON fo.cnpj = l.cnpj_fornecedor
        ORDER BY v.codigo, p.nome""", None),
    "9": ("Produtos mais caros que o preço médio", """
        SELECT nome, variedade, preco_atual
        FROM produto
        WHERE preco_atual > (SELECT AVG(preco_atual) FROM produto)
        ORDER BY preco_atual DESC""", None),
    "10": ("Compras sem cliente cadastrado", """
        SELECT c.codigo, to_char(c.data_hora, 'DD/MM/YYYY HH24:MI') AS data_hora,
               c.forma_pagamento,
               ROUND(SUM(i.quantidade * i.preco_unitario), 2) AS valor_total
        FROM compra c
        JOIN item_compra i ON i.cod_compra = c.codigo
        WHERE c.cpf_cliente IS NULL
        GROUP BY c.codigo, c.data_hora, c.forma_pagamento
        ORDER BY c.data_hora""", None),
    "11": ("Total comprado por forma de pagamento", """
        SELECT c.forma_pagamento,
               COUNT(DISTINCT c.codigo) AS qtd_compras,
               ROUND(SUM(i.quantidade * i.preco_unitario), 2) AS valor_total
        FROM compra c
        JOIN item_compra i ON i.cod_compra = c.codigo
        GROUP BY c.forma_pagamento
        ORDER BY valor_total DESC""", None),
    "12": ("Os 5 produtos mais comprados", """
        SELECT p.nome, p.variedade, SUM(i.quantidade) AS quantidade_comprada
        FROM item_compra i
        JOIN produto p ON p.codigo = i.cod_produto
        GROUP BY p.codigo, p.nome, p.variedade
        ORDER BY quantidade_comprada DESC
        LIMIT 5""", None),
    "13": ("Clientes que mais gastaram", """
        SELECT cl.nome,
               COUNT(DISTINCT c.codigo) AS qtd_compras,
               ROUND(SUM(i.quantidade * i.preco_unitario), 2) AS total_gasto
        FROM cliente cl
        JOIN compra c      ON c.cpf_cliente = cl.cpf
        JOIN item_compra i ON i.cod_compra = c.codigo
        GROUP BY cl.cpf, cl.nome
        ORDER BY total_gasto DESC""", None),
    "14": ("Fornecedores e quantos lotes entregaram", """
        SELECT fo.nome, fo.cidade, COUNT(l.cod_produto) AS qtd_lotes
        FROM fornecedor fo
        LEFT JOIN lote l ON l.cnpj_fornecedor = fo.cnpj
        GROUP BY fo.cnpj, fo.nome, fo.cidade
        ORDER BY qtd_lotes DESC""", None),
    "15": ("Produtos com estoque abaixo de 30", """
        SELECT e.codigo, e.nome, e.variedade, e.qtd_estoque
        FROM (SELECT p.codigo, p.nome, p.variedade,
                     COALESCE((SELECT SUM(l.qtd_recebida) FROM lote l
                               WHERE l.cod_produto = p.codigo), 0)
                   - COALESCE((SELECT SUM(i.quantidade) FROM item_compra i
                               WHERE i.cod_produto = p.codigo), 0) AS qtd_estoque
              FROM produto p) AS e
        WHERE e.qtd_estoque < 30
        ORDER BY e.qtd_estoque""", None),
    "16": ("Lotes e quanto resta de um produto (digite o nome)", """
        SELECT p.nome, p.variedade, l.data_chegada, l.data_validade, l.qtd_recebida,
               l.qtd_recebida - COALESCE(SUM(i.quantidade), 0) AS qtd_restante,
               fo.nome AS fornecedor
        FROM lote l
        JOIN produto p     ON p.codigo = l.cod_produto
        JOIN fornecedor fo ON fo.cnpj  = l.cnpj_fornecedor
        LEFT JOIN item_compra i ON i.cod_produto  = l.cod_produto
                               AND i.data_chegada = l.data_chegada
        WHERE p.nome ILIKE %s
        GROUP BY p.nome, p.variedade, l.cod_produto, l.data_chegada,
                 l.data_validade, l.qtd_recebida, fo.nome
        ORDER BY l.data_chegada""", "busca"),
    "17": ("Quem comprou um produto (digite o nome)", """
        SELECT c.codigo AS compra,
               to_char(c.data_hora, 'DD/MM/YYYY HH24:MI') AS data_hora,
               COALESCE(cl.nome, '(sem cadastro)') AS cliente,
               p.nome AS produto, p.variedade, i.quantidade, i.preco_unitario
        FROM item_compra i
        JOIN compra c  ON c.codigo = i.cod_compra
        JOIN produto p ON p.codigo = i.cod_produto
        LEFT JOIN cliente cl ON cl.cpf = c.cpf_cliente
        WHERE p.nome ILIKE %s
        ORDER BY c.data_hora, c.codigo""", "busca"),
}


# ----------------------------------------------------------------------
# Rotas
# ----------------------------------------------------------------------
@app.route("/")
def index():
    return render_template("index.html")


@app.route("/produtos", methods=["GET", "POST"])
def produtos():
    if request.method == "POST":
        f = request.form
        variedade = f.get("variedade", "").strip() or None
        nomes = sorted({n.strip() for n in f.get("nomes_alternativos", "").split(",")
                        if n.strip()})

        def operacao(cur):
            cur.execute(SQL_INSERIR_PRODUTO, (f["nome"].strip(), variedade,
                                              f["unidade_venda"], f["preco_atual"]))
            cod = cur.fetchone()[0]
            for nome in nomes:
                cur.execute(SQL_INSERIR_NOME_ALT, (cod, nome))

        try:
            transacao(operacao)
            flash("Produto cadastrado.")
        except psycopg2.Error as erro:
            flash(f"Erro ao cadastrar: {erro}")
        return redirect(url_for("produtos"))
    return render_template("produtos.html", linhas=consultar(SQL_PRODUTOS))


@app.route("/clientes", methods=["GET", "POST"])
def clientes():
    if request.method == "POST":
        f = request.form
        cpf = so_digitos(f["cpf"])
        if len(cpf) != 11:
            flash("CPF deve ter 11 dígitos.")
            return redirect(url_for("clientes"))
        try:
            transacao(lambda cur: cur.execute(
                SQL_INSERIR_CLIENTE, (cpf, f["nome"].strip(), so_digitos(f.get("telefone")) or None)))
            flash("Cliente cadastrado.")
        except psycopg2.Error as erro:
            flash(f"Erro ao cadastrar (CPF já existe?): {erro}")
        return redirect(url_for("clientes"))
    return render_template("clientes.html", linhas=consultar(SQL_CLIENTES))


@app.route("/fornecedores", methods=["GET", "POST"])
def fornecedores():
    if request.method == "POST":
        f = request.form
        cnpj = so_digitos(f["cnpj"])
        if len(cnpj) != 14:
            flash("CNPJ deve ter 14 dígitos.")
            return redirect(url_for("fornecedores"))
        try:
            transacao(lambda cur: cur.execute(
                SQL_INSERIR_FORNECEDOR,
                (cnpj, f["nome"].strip(), so_digitos(f.get("telefone")) or None,
                 f.get("cidade", "").strip() or None)))
            flash("Fornecedor cadastrado.")
        except psycopg2.Error as erro:
            flash(f"Erro ao cadastrar (CNPJ já existe?): {erro}")
        return redirect(url_for("fornecedores"))
    return render_template("fornecedores.html", linhas=consultar(SQL_FORNECEDORES))


@app.route("/lotes", methods=["GET", "POST"])
def lotes():
    if request.method == "POST":
        f = request.form
        try:
            transacao(lambda cur: cur.execute(SQL_INSERIR_LOTE, (
                f["cod_produto"], f["data_chegada"], f["qtd_recebida"],
                f["data_validade"], f["cnpj_fornecedor"])))
            flash("Lote registrado.")
        except psycopg2.Error as erro:
            flash(f"Erro ao registrar lote (já existe lote desse produto nessa data?): {erro}")
        return redirect(url_for("lotes"))
    return render_template(
        "lotes.html",
        linhas=consultar(SQL_LOTES),
        produtos=consultar(SQL_LISTA_PRODUTOS),
        fornecedores=consultar("SELECT cnpj, nome FROM fornecedor ORDER BY nome"))


@app.route("/compras", methods=["GET", "POST"])
def compras():
    if request.method == "POST":
        f = request.form
        itens = []
        for i in range(3):
            lote, qtd = f.get(f"lote{i}"), f.get(f"qtd{i}")
            if lote and qtd:
                cod, data = lote.split("|")
                try:
                    itens.append((int(cod), data, Decimal(qtd)))
                except InvalidOperation:
                    flash("Quantidade inválida.")
                    return redirect(url_for("compras"))
        if not itens:
            flash("Informe pelo menos um item.")
            return redirect(url_for("compras"))

        def operacao(cur):
            cur.execute(SQL_INSERIR_COMPRA,
                        (f["forma_pagamento"], f.get("cpf_cliente") or None))
            cod_compra = cur.fetchone()[0]
            for cod_prod, data, qtd in itens:
                cur.execute(SQL_RESTANTE_LOTE, (cod_prod, data))
                restante = cur.fetchone()[0]
                if qtd > restante:
                    raise ValueError(f"Estoque insuficiente no lote (restam {restante}).")
                cur.execute(SQL_INSERIR_ITEM, (cod_compra, cod_prod, data, qtd, cod_prod))

        try:
            transacao(operacao)
            flash("Compra registrada.")
        except (ValueError, psycopg2.Error) as erro:
            flash(f"Compra cancelada: {erro}")
        return redirect(url_for("compras"))

    disponiveis = [l for l in consultar(SQL_LOTES) if l["qtd_restante"] > 0]
    return render_template("compras.html", linhas=consultar(SQL_COMPRAS),
                           lotes=disponiveis, clientes=consultar(SQL_CLIENTES))


@app.route("/consultas")
def consultas():
    q = request.args.get("q", "1")
    if q not in CONSULTAS:
        q = "1"
    titulo, sql, tipo = CONSULTAS[q]
    cpf = request.args.get("cpf")
    busca = request.args.get("busca", "").strip()
    clientes_lista, linhas = [], None
    if tipo == "cliente":
        clientes_lista = consultar(SQL_CLIENTES)
        if cpf:
            linhas = consultar(sql, (cpf,))
    elif tipo == "busca":
        if busca:
            padrao = f"%{busca}%"
            linhas = consultar(sql, (padrao,) * sql.count("%s"))
    else:
        linhas = consultar(sql)
    return render_template("consultas.html", consultas=CONSULTAS, q=q, titulo=titulo,
                           tipo=tipo, linhas=linhas, clientes=clientes_lista,
                           cpf=cpf, busca=busca)


if __name__ == "__main__":
    app.run(host=os.environ.get("HOST", "127.0.0.1"),
            debug=os.environ.get("FLASK_DEBUG", "1") == "1")
