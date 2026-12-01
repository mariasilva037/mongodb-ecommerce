-- =====================================================================
-- Contexto FINANCEIRO (PostgreSQL) - Parte 3 (Bônus)
-- Transação de pagamento de fatura que FALHA se o saldo for insuficiente.
--
-- Execute antes o 01_faturas.sql. Depois, de preferência cole um cenário
-- por vez para acompanhar o que acontece:
--   psql -U postgres -d erp_financeiro -f financeiro/02_transacao_saldo.sql
--
-- Por que funciona: a coluna contas.saldo tem CHECK (saldo >= 0). Se o
-- UPDATE deixaria o saldo negativo, o banco rejeita o comando com erro e a
-- transação inteira deve ser desfeita (ROLLBACK). Os dois UPDATEs formam
-- uma unidade: ou acontecem juntos, ou nenhum acontece (atomicidade).
-- =====================================================================

-- ---------------------------------------------------------------------
-- CENÁRIO A: saldo suficiente -> COMMIT
-- Ana (saldo 500,00) paga a fatura PED-1001 (350,00).
-- ---------------------------------------------------------------------
BEGIN;

UPDATE contas
   SET saldo = saldo - 350.00
 WHERE id = 1;

UPDATE faturas
   SET status = 'PAGA'
 WHERE pedido_id = 'PED-1001';

COMMIT;

-- Esperado: saldo da Ana = 150,00 e fatura PED-1001 = PAGA
SELECT c.cliente, c.saldo, f.pedido_id, f.status
FROM contas c
JOIN faturas f ON f.conta_id = c.id
ORDER BY f.pedido_id;

-- ---------------------------------------------------------------------
-- CENÁRIO B: saldo insuficiente -> erro e ROLLBACK
-- Bruno (saldo 50,00) tenta pagar a fatura PED-1002 (120,00).
-- O primeiro UPDATE falha com:
--   ERROR: new row for relation "contas" violates check constraint ...
-- A transação fica abortada; o ROLLBACK desfaz tudo.
-- ---------------------------------------------------------------------
BEGIN;

UPDATE contas
   SET saldo = saldo - 120.00
 WHERE id = 2;                      -- <- falha aqui (saldo ficaria -70,00)

UPDATE faturas
   SET status = 'PAGA'
 WHERE pedido_id = 'PED-1002';      -- não é executado (transação abortada)

ROLLBACK;

-- Esperado: saldo do Bruno continua 50,00 e a fatura PED-1002 continua PENDENTE
SELECT c.cliente, c.saldo, f.pedido_id, f.status
FROM contas c
JOIN faturas f ON f.conta_id = c.id
ORDER BY f.pedido_id;

-- ---------------------------------------------------------------------
-- Alternativa: verificar o saldo ANTES de debitar (sem depender do erro).
-- O UPDATE só acontece se saldo >= valor; se afetar 0 linhas, a aplicação
-- sabe que o saldo é insuficiente e faz ROLLBACK.
-- ---------------------------------------------------------------------
-- BEGIN;
-- UPDATE contas SET saldo = saldo - 120.00 WHERE id = 2 AND saldo >= 120.00;
-- -- se "UPDATE 0": saldo insuficiente -> ROLLBACK;
-- -- se "UPDATE 1": segue para atualizar a fatura e fazer COMMIT.
-- ROLLBACK;
