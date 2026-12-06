-- =====================================================================
-- Entregável: MER, Normalização (3FN), PK e FK
-- Tema: E-commerce | SGBD: PostgreSQL
-- Script DDL: criação das tabelas com PRIMARY KEY e FOREIGN KEY
-- =====================================================================

DROP TABLE IF EXISTS pagamento   CASCADE;
DROP TABLE IF EXISTS item_pedido CASCADE;
DROP TABLE IF EXISTS pedido      CASCADE;
DROP TABLE IF EXISTS produto     CASCADE;
DROP TABLE IF EXISTS categoria   CASCADE;
DROP TABLE IF EXISTS endereco    CASCADE;
DROP TABLE IF EXISTS cliente     CASCADE;

-- ---------------------------------------------------------------------
-- CLIENTE
-- ---------------------------------------------------------------------
CREATE TABLE cliente (
    id_cliente     INT GENERATED ALWAYS AS IDENTITY,
    nome           VARCHAR(100) NOT NULL,
    email          VARCHAR(150) NOT NULL,
    cpf            CHAR(11)     NOT NULL,
    telefone       VARCHAR(20),
    data_cadastro  DATE         NOT NULL DEFAULT CURRENT_DATE,
    CONSTRAINT pk_cliente       PRIMARY KEY (id_cliente),
    CONSTRAINT uq_cliente_email UNIQUE (email),
    CONSTRAINT uq_cliente_cpf   UNIQUE (cpf)
);

-- ---------------------------------------------------------------------
-- ENDERECO (1 cliente : N endereços)
-- ---------------------------------------------------------------------
CREATE TABLE endereco (
    id_endereco  INT GENERATED ALWAYS AS IDENTITY,
    id_cliente   INT          NOT NULL,
    logradouro   VARCHAR(150) NOT NULL,
    numero       VARCHAR(10)  NOT NULL,
    complemento  VARCHAR(50),
    bairro       VARCHAR(80)  NOT NULL,
    cidade       VARCHAR(80)  NOT NULL,
    uf           CHAR(2)      NOT NULL,
    cep          CHAR(8)      NOT NULL,
    CONSTRAINT pk_endereco         PRIMARY KEY (id_endereco),
    CONSTRAINT fk_endereco_cliente FOREIGN KEY (id_cliente)
        REFERENCES cliente (id_cliente) ON DELETE CASCADE
);

-- ---------------------------------------------------------------------
-- CATEGORIA (1 categoria : N produtos)
-- ---------------------------------------------------------------------
CREATE TABLE categoria (
    id_categoria  INT GENERATED ALWAYS AS IDENTITY,
    nome          VARCHAR(80) NOT NULL,
    descricao     VARCHAR(255),
    CONSTRAINT pk_categoria      PRIMARY KEY (id_categoria),
    CONSTRAINT uq_categoria_nome UNIQUE (nome)
);

-- ---------------------------------------------------------------------
-- PRODUTO
-- ---------------------------------------------------------------------
CREATE TABLE produto (
    id_produto    INT GENERATED ALWAYS AS IDENTITY,
    id_categoria  INT           NOT NULL,
    nome          VARCHAR(120)  NOT NULL,
    descricao     VARCHAR(255),
    preco         NUMERIC(10,2) NOT NULL,
    estoque       INT           NOT NULL DEFAULT 0,
    CONSTRAINT pk_produto           PRIMARY KEY (id_produto),
    CONSTRAINT fk_produto_categoria FOREIGN KEY (id_categoria)
        REFERENCES categoria (id_categoria),
    CONSTRAINT ck_produto_preco   CHECK (preco >= 0),
    CONSTRAINT ck_produto_estoque CHECK (estoque >= 0)
);

-- ---------------------------------------------------------------------
-- PEDIDO (1 cliente : N pedidos)
-- Obs.: NÃO existe coluna valor_total (seria dependência transitiva).
--       O total é calculado por query (ver 03_consultas.sql).
-- ---------------------------------------------------------------------
CREATE TABLE pedido (
    id_pedido     INT GENERATED ALWAYS AS IDENTITY,
    id_cliente    INT         NOT NULL,
    id_endereco   INT         NOT NULL,   -- endereço de entrega
    data_pedido   TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status        VARCHAR(20) NOT NULL DEFAULT 'PENDENTE',
    CONSTRAINT pk_pedido          PRIMARY KEY (id_pedido),
    CONSTRAINT fk_pedido_cliente  FOREIGN KEY (id_cliente)
        REFERENCES cliente (id_cliente),
    CONSTRAINT fk_pedido_endereco FOREIGN KEY (id_endereco)
        REFERENCES endereco (id_endereco),
    CONSTRAINT ck_pedido_status CHECK
        (status IN ('PENDENTE','PAGO','ENVIADO','ENTREGUE','CANCELADO'))
);

-- ---------------------------------------------------------------------
-- ITEM_PEDIDO: tabela associativa do N:N entre PEDIDO e PRODUTO
-- PK composta = FK de pedido + FK de produto
-- preco_unitario guarda o preço PRATICADO na venda (histórico), pois o
-- preço do produto pode mudar depois. Não é redundância: é outro fato.
-- ---------------------------------------------------------------------
CREATE TABLE item_pedido (
    id_pedido       INT           NOT NULL,
    id_produto      INT           NOT NULL,
    quantidade      INT           NOT NULL,
    preco_unitario  NUMERIC(10,2) NOT NULL,
    CONSTRAINT pk_item_pedido    PRIMARY KEY (id_pedido, id_produto),
    CONSTRAINT fk_item_pedido    FOREIGN KEY (id_pedido)
        REFERENCES pedido (id_pedido) ON DELETE CASCADE,
    CONSTRAINT fk_item_produto   FOREIGN KEY (id_produto)
        REFERENCES produto (id_produto),
    CONSTRAINT ck_item_quantidade CHECK (quantidade > 0),
    CONSTRAINT ck_item_preco      CHECK (preco_unitario >= 0)
);

-- ---------------------------------------------------------------------
-- PAGAMENTO (1 pedido : 1 pagamento)
-- O UNIQUE em id_pedido é o que transforma o 1:N em 1:1.
-- ---------------------------------------------------------------------
CREATE TABLE pagamento (
    id_pagamento    INT GENERATED ALWAYS AS IDENTITY,
    id_pedido       INT         NOT NULL,
    metodo          VARCHAR(20) NOT NULL,
    status          VARCHAR(20) NOT NULL DEFAULT 'AGUARDANDO',
    data_pagamento  TIMESTAMP,
    CONSTRAINT pk_pagamento        PRIMARY KEY (id_pagamento),
    CONSTRAINT uq_pagamento_pedido UNIQUE (id_pedido),
    CONSTRAINT fk_pagamento_pedido FOREIGN KEY (id_pedido)
        REFERENCES pedido (id_pedido) ON DELETE CASCADE,
    CONSTRAINT ck_pagamento_metodo CHECK
        (metodo IN ('PIX','CARTAO_CREDITO','CARTAO_DEBITO','BOLETO')),
    CONSTRAINT ck_pagamento_status CHECK
        (status IN ('AGUARDANDO','PAGO','RECUSADO','ESTORNADO'))
);
