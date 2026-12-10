# Sacolão - sistema de controle de estoque e compras

Trabalho prático de CSI602 - Banco de Dados I (UFOP).

Aplicação web em Python (Flask) conectada ao PostgreSQL. Todo o SQL está escrito
à mão em `app.py` (o `psycopg2` é usado apenas para a conexão, sem ORM).
Todas as inserções e consultas são feitas pela interface web.

## O que o sistema faz

- Cadastro de produtos (com variedade e nomes alternativos), fornecedores e clientes
- Registro da chegada de lotes (validade, quantidade e fornecedor)
- Registro de compras, com os itens saindo de lotes específicos
- Consultas: estoque, lotes perto do vencimento, produtos nunca comprados,
  faturamento, compras por cliente, busca por nome popular, fornecedor dos itens

## Opção A - Rodar com Docker (um comando)

Precisa do Docker instalado (Docker Desktop no Windows/Mac; no Linux,
`docker.io` e `docker-compose`). Na pasta do projeto:

    docker compose up --build

(Em instalações antigas, use `docker-compose up --build`.)
Aguarde alguns segundos na primeira vez (o banco é criado e povoado sozinho)
e abra http://localhost:5000. Para parar: `Ctrl+C`; para apagar o banco e
recomeçar: `docker compose down -v`.

## Opção B - Rodar sem Docker

Precisa de Python 3 e PostgreSQL instalados.

1. Instalar as bibliotecas: `pip install -r requirements.txt`
2. Criar o banco: `createdb sacolao` (ou, pelo psql, `CREATE DATABASE sacolao;`)
3. Criar e povoar as tabelas:
   `psql -d sacolao -f banco/sacolao_criar.sql`
   `psql -d sacolao -f banco/sacolao_povoar.sql`
4. Se o PostgreSQL pedir usuário/senha, defina as variáveis antes de iniciar
   (Linux/Mac: `export PGUSER=... PGPASSWORD=...`; Windows PowerShell:
   `$env:PGUSER="..."; $env:PGPASSWORD="..."`)
5. Iniciar: `python app.py` e abrir http://127.0.0.1:5000

Obs.: o `psql` é usado apenas para executar os scripts de criação e povoamento
do banco (Etapa 4). O sistema em si acessa o banco somente pela aplicação.

## Estrutura

- `app.py`: rotas e consultas SQL
- `templates/`: páginas HTML
- `banco/`: scripts SQL (criação, povoamento e consultas de exemplo)
- `Dockerfile`, `docker-compose.yml`, `requirements.txt`: execução com Docker
