-- =====================================================================
-- Contexto FINANCEIRO (PostgreSQL) - Parte 2
-- Foco: consistência (ACID), integridade referencial e restrições.
--
-- Como executar:  psql -U postgres -d erp_financeiro -f financeiro/01_faturas.sql
-- (ou cole os comandos no pgAdmin / Query Tool do serviço que você usar)
-- =====================================================================

-- Recomeça do zero para poder rodar o script várias vezes
DROP TABLE IF EXISTS faturas;
DROP TABLE IF EXISTS contas;

-- Conta do cliente. O CHECK impede saldo negativo: é o próprio banco que
-- garante essa regra, mesmo que a aplicação tenha um erro.
CREATE TABLE contas (
    id      SERIAL PRIMARY KEY,
    cliente VARCHAR(100)   NOT NULL,
    saldo   NUMERIC(12, 2) NOT NULL DEFAULT 0 CHECK (saldo >= 0)
);

-- Faturas geradas a partir dos pedidos do contexto de Vendas.
-- pedido_id é UNIQUE: o mesmo pedido nunca gera duas faturas.
CREATE TABLE faturas (
    id           SERIAL PRIMARY KEY,
    pedido_id    VARCHAR(20)    NOT NULL UNIQUE,
    conta_id     INT            NOT NULL REFERENCES contas (id),
    valor_total  NUMERIC(12, 2) NOT NULL CHECK (valor_total > 0),
    status       VARCHAR(20)    NOT NULL DEFAULT 'PENDENTE'
                 CHECK (status IN ('PENDENTE', 'PAGA', 'CANCELADA')),
    data_emissao DATE           NOT NULL DEFAULT CURRENT_DATE
);

-- Contas dos clientes
INSERT INTO contas (cliente, saldo) VALUES
    ('Ana Souza', 500.00),
    ('Bruno Lima', 50.00);

-- Dois registros de faturas
INSERT INTO faturas (pedido_id, conta_id, valor_total) VALUES
    ('PED-1001', 1, 350.00),
    ('PED-1002', 2, 120.00);

-- Conferência
SELECT * FROM contas;
SELECT * FROM faturas;

-- SUM do valor total faturado (resultado esperado: 470.00)
SELECT SUM(valor_total) AS total_faturado
FROM faturas;

-- Extra: total faturado por status
SELECT status, COUNT(*) AS quantidade, SUM(valor_total) AS total
FROM faturas
GROUP BY status;
