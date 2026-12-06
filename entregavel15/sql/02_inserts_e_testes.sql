-- =====================================================================
-- Dados de teste + prova de que PKs e FKs funcionam
-- Rode DEPOIS do 01_ddl.sql
-- =====================================================================

-- 1) Inserções válidas (ordem respeita as FKs: pai antes do filho) -----

INSERT INTO categoria (nome, descricao) VALUES
    ('Eletrônicos', 'Computadores e acessórios'),
    ('Livros',      'Livros técnicos e didáticos');

INSERT INTO produto (id_categoria, nome, descricao, preco, estoque) VALUES
    (1, 'Notebook 14"',          'Notebook 8GB RAM / 256GB SSD', 3500.00, 10),
    (1, 'Mouse sem fio',         'Mouse óptico 2.4GHz',            80.00, 50),
    (2, 'Livro Banco de Dados',  'Introdução a modelagem e SQL',  120.00, 20);

INSERT INTO cliente (nome, email, cpf, telefone) VALUES
    ('Ana Souza',  'ana@email.com',   '11111111111', '98 99999-0001'),
    ('Bruno Lima', 'bruno@email.com', '22222222222', '98 99999-0002');

INSERT INTO endereco (id_cliente, logradouro, numero, bairro, cidade, uf, cep) VALUES
    (1, 'Rua das Palmeiras', '100', 'Centro',    'São Luís', 'MA', '65000000'),
    (2, 'Av. dos Holandeses', '250', 'Calhau',   'São Luís', 'MA', '65070000');

INSERT INTO pedido (id_cliente, id_endereco, status) VALUES
    (1, 1, 'PAGO'),
    (2, 2, 'PENDENTE');

INSERT INTO item_pedido (id_pedido, id_produto, quantidade, preco_unitario) VALUES
    (1, 1, 1, 3500.00),
    (1, 2, 2,   80.00),
    (2, 3, 1,  120.00);

INSERT INTO pagamento (id_pedido, metodo, status, data_pagamento) VALUES
    (1, 'PIX', 'PAGO', CURRENT_TIMESTAMP);

-- 2) Prova do JOIN: as FKs ligam as tabelas corretamente ----------------

SELECT p.id_pedido,
       c.nome       AS cliente,
       pr.nome      AS produto,
       i.quantidade,
       i.preco_unitario
FROM pedido p
JOIN cliente     c  ON c.id_cliente = p.id_cliente
JOIN item_pedido i  ON i.id_pedido  = p.id_pedido
JOIN produto     pr ON pr.id_produto = i.id_produto
ORDER BY p.id_pedido;

-- 3) BÔNUS: violações de integridade (cada comando deve FALHAR) ---------
-- Rode um por vez e tire print do erro para colocar no README.

-- 3.1) FK inexistente: cliente 999 não existe
INSERT INTO pedido (id_cliente, id_endereco, status) VALUES (999, 1, 'PENDENTE');
-- ERRO esperado:
-- violates foreign key constraint "fk_pedido_cliente"
-- DETAIL: Key (id_cliente)=(999) is not present in table "cliente".

-- 3.2) PK duplicada: o item (pedido 1, produto 1) já existe
INSERT INTO item_pedido (id_pedido, id_produto, quantidade, preco_unitario)
VALUES (1, 1, 3, 3500.00);
-- ERRO esperado:
-- duplicate key value violates unique constraint "pk_item_pedido"
-- DETAIL: Key (id_pedido, id_produto)=(1, 1) already exists.

-- 3.3) Registro órfão ao excluir: produto 1 está em um item de pedido
DELETE FROM produto WHERE id_produto = 1;
-- ERRO esperado:
-- update or delete on table "produto" violates foreign key constraint
-- "fk_item_produto" on table "item_pedido"

-- 3.4) 1:1 garantido: segundo pagamento para o mesmo pedido
INSERT INTO pagamento (id_pedido, metodo) VALUES (1, 'BOLETO');
-- ERRO esperado:
-- duplicate key value violates unique constraint "uq_pagamento_pedido"
