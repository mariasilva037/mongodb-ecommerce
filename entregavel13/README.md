# ERP com Persistência Poliglota – Vendas, Estoque e Financeiro

Entregável de Banco de Dados – arquitetura de um sistema complexo dividido em contextos.

**Autora:** Maria Eduarda Soares da Silva

## Visão geral

O sistema é um ERP de uma loja com produtos de categorias bem diferentes (eletrônicos, roupas, acessórios). Em vez de um único banco para tudo, o sistema é dividido em três **contextos** (ideia do *Domain-Driven Design*). Cada contexto tem as suas próprias entidades e o seu próprio banco, escolhido conforme o tipo de dado e a necessidade de consistência.

| Contexto | SGBD | Tipo | Foco |
|---|---|---|---|
| **Vendas** | Redis | Chave-valor (memória) | Baixa latência e TTL |
| **Estoque** | MongoDB | Documentos | Flexibilidade de esquema |
| **Financeiro** | PostgreSQL | Relacional | Consistência (ACID) |

## Parte 1 – Contextos, limites e escolha do SGBD

### Contexto de Vendas → Redis

- **Limite:** tudo o que acontece desde que o cliente entra na loja até clicar em "finalizar compra": sessão, carrinho e o evento de pedido finalizado. Não calcula valores contábeis nem controla o estoque físico.
- **Entidades:** `Sessao`, `Carrinho`, `ItemCarrinho`, `PedidoFinalizado` (evento).
- **Por que Redis:**
  - O carrinho é lido e alterado a cada clique, e a resposta precisa vir em milissegundos. O Redis guarda tudo em memória.
  - O carrinho é um dado temporário. O **TTL** apaga sozinho os carrinhos abandonados (`EXPIRE cart:user:{id} 86400`), sem rotina de limpeza.
  - O Hash (`HSET`, `HINCRBY`) altera a quantidade de um item sem reescrever o carrinho inteiro.
  - Perder um carrinho em um caso extremo é aceitável, então não precisamos de transações complexas aqui.
- **CAP:** prioriza **disponibilidade e performance** (tendência AP). É melhor mostrar um carrinho levemente desatualizado do que travar a loja.

### Contexto de Estoque → MongoDB

- **Limite:** o catálogo físico: quais produtos existem, onde estão guardados e quantas unidades há. Não sabe quanto o cliente pagou.
- **Entidades:** `Produto`, `Localizacao` (subdocumento), `Variacao` (array de subdocumentos) e, opcionalmente, `MovimentacaoEstoque`.
- **Por que MongoDB:**
  - Na loja, um celular tem muitos atributos (tela, bateria, memória, câmera) e uma capinha tem só dois (cor e modelo compatível). No modelo relacional isso exigiria uma tabela por tipo de produto ou várias tabelas extras com JOINs. No modelo de documentos, cada produto traz os próprios atributos na mesma coleção, sem alterar o esquema.
  - Novas categorias de produto podem ser cadastradas sem migração de tabelas.
  - A baixa de estoque é uma operação atômica em um único documento (`updateOne` com `$inc` e filtro `quantidade >= n`).
- **CAP:** o MongoDB permite escolher o nível de consistência; no estoque, usamos leituras e escritas confiáveis, porque vender um produto que não existe é um problema real.

### Contexto Financeiro → PostgreSQL

- **Limite:** tudo o que envolve dinheiro: faturas, contas e saldos. Não sabe o que há no carrinho nem onde o produto está guardado.
- **Entidades:** `Conta` (cliente e saldo), `Fatura` e `Transacao`.
- **Por que PostgreSQL:**
  - Dinheiro exige **transações ACID**: o débito do saldo e a mudança de status da fatura acontecem juntos, ou nenhum dos dois acontece (`BEGIN`, `COMMIT`, `ROLLBACK`).
  - Restrições do próprio banco garantem as regras: `CHECK (saldo >= 0)`, `UNIQUE (pedido_id)` e chave estrangeira entre fatura e conta.
  - Relatórios com `SUM`, `GROUP BY` e `JOIN` são naturais em SQL.
  - O esquema é estável e bem definido, então a rigidez das tabelas é uma vantagem.
- **CAP:** prioriza **consistência** (tendência CP). Um erro de saldo é pior do que um atraso.

## Estrutura do repositório

```
.
├── README.md
├── financeiro/
│   ├── 01_faturas.sql            # Parte 2: tabelas, 2 registros e SUM
│   └── 02_transacao_saldo.sql    # Bônus: transação que falha sem saldo
├── estoque/
│   └── 01_produtos.js            # Parte 2: produtos com atributos variáveis
└── vendas/
    └── 01_carrinho_sessao.redis  # Parte 2: sessão, carrinho e TTL
```

## Como executar

- **Financeiro (PostgreSQL):** `psql -U postgres -d erp_financeiro -f financeiro/01_faturas.sql` e depois `02_transacao_saldo.sql`. Também funciona colando os comandos em uma ferramenta de consultas (pgAdmin ou o editor SQL do serviço usado).
- **Estoque (MongoDB):** `mongosh --file estoque/01_produtos.js` ou colando no shell do Compass.
- **Vendas (Redis):** rodar os comandos de `vendas/01_carrinho_sessao.redis` um a um no `redis-cli` ou no Workbench do Redis Insight.

## Parte 3 – Integração assíncrona entre os contextos

Os bancos **não se comunicam diretamente**. Cada contexto é dono dos seus dados e conversa com os outros por meio de **eventos**, publicados em uma fila ou *broker* de mensagens (por exemplo Kafka ou RabbitMQ em produção; no exemplo do repositório usamos um *Stream* do Redis, com `XADD`).

**Cenário: o cliente finaliza uma compra**

1. **Vendas (Redis):** o cliente clica em "finalizar". O contexto de Vendas publica o evento `PedidoFinalizado` (pedido, cliente, itens e valor) e apaga o carrinho (`DEL cart:user:{id}`). Para o cliente, a resposta é imediata.
2. **Estoque (MongoDB):** o serviço de Estoque consome o evento e dá baixa em cada item com `updateOne` + `$inc`. Se a baixa não for possível (estoque insuficiente), publica um evento de falha (`EstoqueInsuficiente`).
3. **Financeiro (PostgreSQL):** o serviço Financeiro consome o mesmo evento e, em uma transação, cria a fatura e debita o saldo. Como `pedido_id` é `UNIQUE`, se o mesmo evento chegar duas vezes a fatura não é duplicada (**idempotência**).
4. **Falhas:** se o Financeiro recusar o pagamento (saldo insuficiente), publica `PagamentoRecusado`, e o Estoque devolve as unidades com uma operação de compensação (padrão **Saga**). Cada passo desfaz o anterior por um evento, e não por uma transação única entre bancos diferentes.

```
Vendas (Redis) --PedidoFinalizado--> [ fila de eventos ] --> Estoque (MongoDB)
                                                         \-> Financeiro (PostgreSQL)
Financeiro --PagamentoRecusado--> [ fila de eventos ] --> Estoque (devolve unidades)
```

**Consequência:** a consistência entre os contextos é **eventual**. Por alguns instantes o estoque pode ainda não ter sido baixado enquanto a fatura já existe. É o preço de manter os contextos independentes, rápidos e sem um ponto único de falha. Para não perder eventos, usa-se o padrão *Outbox*: o serviço grava o evento no próprio banco e só depois o envia à fila.

## Parte 4 – Reflexão: Polyglot Persistence

**O que é?**
Persistência poliglota é a prática de usar **vários tipos de banco de dados no mesmo sistema**, cada um para o tipo de dado e o padrão de acesso em que é melhor.

**Por que ERPs e e-commerces não usam um único banco para tudo?**
Porque as partes do sistema têm necessidades muito diferentes:

- o **carrinho** precisa de velocidade e é descartável;
- o **estoque** tem produtos com atributos variados;
- o **financeiro** precisa de consistência total e de relatórios.

Um único banco acaba sendo ruim em alguma delas. Se usássemos só o relacional, o catálogo viraria um conjunto de tabelas e JOINs difíceis de manter, e o carrinho sobrecarregaria o banco principal com leituras e escritas constantes. Se usássemos só o Redis, ou só documentos, perderíamos as garantias de transação e a integridade exigidas pelo dinheiro. Usar o banco certo para cada problema evita gargalos de performance e simplifica a modelagem de cada contexto.

**O custo:** mais tecnologias para operar, e a consistência entre os contextos passa a ser eventual, exigindo eventos, idempotência e compensações. A persistência poliglota compensa quando os contextos são realmente diferentes, e em sistemas pequenos um único banco pode ser suficiente.
