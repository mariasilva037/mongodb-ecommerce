# MER, Normalização (3FN) e Chaves: E-commerce

Entregável individual de Banco de Dados. Autora: **Maria Eduarda Soares da Silva**.

SGBD: PostgreSQL.

## Estrutura do repositório

```
.
├── README.md
├── docs/
│   ├── mer-conceitual.png
│   ├── modelo-logico.png
│   └── modelo-logico.dbml
└── sql/
    ├── 01_ddl.sql
    └── 02_inserts_e_testes.sql
```

---

## Parte 1: Modelagem Conceitual (MER)

### Entidades e atributos

| Entidade | Atributos |
|---|---|
| Cliente | id, nome, email, cpf, telefone, data de cadastro |
| Endereço | id, logradouro, número, complemento, bairro, cidade, UF, CEP |
| Categoria | id, nome, descrição |
| Produto | id, nome, descrição, preço, estoque |
| Pedido | id, data, status |
| Pagamento | id, método, status, data do pagamento |

### Relacionamentos e cardinalidades

| Relacionamento | Cardinalidade | Leitura |
|---|---|---|
| Cliente possui Endereço | 1:N | Um cliente tem vários endereços; cada endereço pertence a um cliente |
| Cliente realiza Pedido | 1:N | Um cliente faz vários pedidos; cada pedido é de um cliente |
| Endereço recebe Pedido | 1:N | Um endereço pode receber vários pedidos; cada pedido é entregue em um endereço |
| Categoria classifica Produto | 1:N | Uma categoria tem vários produtos; cada produto tem uma categoria |
| **Pedido contém Produto** | **N:N** | Um pedido tem vários produtos; um produto aparece em vários pedidos |
| Pedido é pago por Pagamento | 1:1 | Um pedido tem um pagamento; cada pagamento é de um pedido |

Diagrama conceitual:

![MER conceitual](docs/mer-conceitual.png)

---

## Parte 2: Modelo Lógico, Normalização e Chaves

### Do conceitual para o lógico

- Cada entidade virou uma tabela.
- Cada relacionamento **1:N** virou uma **FK** no lado "N".
- O relacionamento **1:1** (Pedido–Pagamento) virou uma FK com restrição `UNIQUE`.
- O relacionamento **N:N** (Pedido–Produto) virou a **tabela associativa `item_pedido`**, com PK composta pelas duas FKs. Os atributos do relacionamento (`quantidade` e `preco_unitario`) ficam nela.

### Tabelas, PKs e FKs

| Tabela | PK | FKs |
|---|---|---|
| cliente | id_cliente | (nenhuma) |
| endereco | id_endereco | id_cliente → cliente |
| categoria | id_categoria | (nenhuma) |
| produto | id_produto | id_categoria → categoria |
| pedido | id_pedido | id_cliente → cliente; id_endereco → endereco |
| item_pedido | (id_pedido, id_produto) | id_pedido → pedido; id_produto → produto |
| pagamento | id_pagamento | id_pedido → pedido (UNIQUE) |

### Aplicação da normalização

**1FN: atributos atômicos.** Nenhuma coluna guarda lista ou grupo repetido. Os produtos de um pedido não ficam numa coluna com vários valores: cada produto é uma linha em `item_pedido`. O endereço foi separado em logradouro, número, bairro, cidade, UF e CEP.

**2FN: sem dependência parcial.** Só importa nas tabelas com PK composta, que aqui é `item_pedido (id_pedido, id_produto)`. Os atributos dela (`quantidade` e `preco_unitario`) dependem do **par completo**: a quantidade de *um produto em um pedido*. Dados que dependem só do produto (nome, descrição) ficam em `produto`, e dados que dependem só do pedido (data, status) ficam em `pedido`.

**3FN: sem dependência transitiva.** Nenhum atributo não-chave depende de outro atributo não-chave. Duas decisões mostram isso:

- **`valor_total` não é armazenado em `pedido`.** Ele é derivado de `quantidade` e `preco_unitario`, que dependem da chave do item e não de `id_pedido`. Guardá-lo seria uma dependência transitiva e abriria espaço para inconsistência. O total é calculado por `SUM(quantidade * preco_unitario)`.
- **`preco_unitario` fica em `item_pedido` de propósito.** Ele não duplica `produto.preco`: registra o preço *no momento da venda*. Se o preço do produto mudar depois, o histórico do pedido continua correto. É outro fato, não redundância.

Observação: em `endereco`, o CEP determina cidade e UF. Estritamente, isso seria uma dependência transitiva. Mantive esses campos na tabela por praticidade, já que o CEP varia por logradouro e uma tabela de CEPs fugiria do escopo do projeto.

### Script DDL

Veja [`sql/01_ddl.sql`](sql/01_ddl.sql). Ele contém as constraints de `PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE`, `NOT NULL` e `CHECK`.

Diagrama lógico (gerado com o código de [`docs/modelo-logico.dbml`](docs/modelo-logico.dbml) no dbdiagram.io):

![Modelo lógico](docs/modelo-logico.png)

---

## Parte 3: Execução e testes

### Como executar

```bash
createdb ecommerce_mer
psql -d ecommerce_mer -f sql/01_ddl.sql
psql -d ecommerce_mer -f sql/02_inserts_e_testes.sql
```

O script `02_inserts_e_testes.sql` insere dados em categorias, produtos, clientes, endereços, pedidos, itens e pagamentos. Em seguida, um `JOIN` entre `pedido`, `cliente`, `item_pedido` e `produto` comprova que as FKs ligam as tabelas.

### Bônus: violações de integridade

| Teste | Comando | Erro do PostgreSQL |
|---|---|---|
| FK inexistente | `INSERT INTO pedido ... id_cliente = 999` | `violates foreign key constraint "fk_pedido_cliente"` |
| PK duplicada | repetir `(id_pedido=1, id_produto=1)` em `item_pedido` | `duplicate key value violates unique constraint "pk_item_pedido"` |
| Excluir registro referenciado | `DELETE FROM produto WHERE id_produto = 1` | `violates foreign key constraint "fk_item_produto"` |
| 1:1 violado | segundo pagamento para o pedido 1 | `duplicate key value violates unique constraint "uq_pagamento_pedido"` |

### Desafio de normalização: antes e depois

**Tabela desnormalizada** (tudo em uma só):

| id_pedido | cliente_nome | cliente_email | cliente_cidade | produtos | precos | categoria |
|---|---|---|---|---|---|---|
| 1 | Ana Souza | ana@email.com | São Luís | Notebook, Mouse | 3500, 80 | Eletrônicos, Eletrônicos |
| 2 | Bruno Lima | bruno@email.com | São Luís | Livro Banco de Dados | 120 | Livros |
| 3 | Ana Souza | ana@email.com | São Luís | Mouse | 80 | Eletrônicos |

**Anomalias que essa tabela tem:**

- **Inserção:** não dá para cadastrar um produto ou cliente novo sem criar um pedido junto.
- **Atualização:** se a Ana trocar de e-mail, é preciso alterar todas as linhas dela. Esquecer uma deixa o banco inconsistente, com dois e-mails para a mesma pessoa.
- **Exclusão:** se o pedido 2 for apagado, o cliente Bruno e o Livro Banco de Dados desaparecem do banco junto com ele.
- **1FN violada:** `produtos`, `precos` e `categoria` guardam vários valores na mesma célula.

**Como cada forma normal resolveu:**

1. **1FN:** cada produto do pedido virou uma linha, `(id_pedido, id_produto, quantidade, preco_unitario)`.
2. **2FN:** o nome do produto e a categoria dependiam só de `id_produto`, e não do par `(id_pedido, id_produto)`. Foram para a tabela `produto`.
3. **3FN:** nome, e-mail e cidade do cliente dependiam de `id_cliente`, e não de `id_pedido`. Foram para `cliente`, e o pedido guarda só `id_cliente`.

**Resultado:** o e-mail da Ana existe em **um único lugar**. Alterar, cadastrar ou excluir um dado não afeta os outros.

---

## Parte 4: Reflexão

**Por que a normalização (até a 3FN) é crucial para evitar anomalias de inserção, atualização e exclusão?**

A normalização organiza os dados para que cada fato seja guardado em um único lugar. Quando o mesmo dado se repete em várias linhas, o banco fica sujeito a três problemas. Na **inserção**, não é possível registrar um fato sem registrar outro junto, como um cliente sem pedido. Na **atualização**, mudar um dado exige mexer em muitas linhas, e se alguma for esquecida o banco passa a se contradizer. Na **exclusão**, apagar um registro pode eliminar sem querer informações de outra coisa que estava misturada nele. Ao levar o modelo até a 3FN, cada tabela fala de um único assunto e cada atributo depende da chave, de toda a chave e só da chave. Isso reduz a redundância e evita inconsistência.

**Qual o papel da Chave Primária (PK) e da Chave Estrangeira (FK) para garantir a integridade dos dados?**

A **PK** garante que cada registro seja único e identificável, pois o banco recusa duas linhas com a mesma chave, como mostrou o teste do `item_pedido`. A **FK** garante a integridade referencial: um registro só pode apontar para outro que exista, e não é possível apagar algo que ainda é referenciado. Foi o que os testes mostraram com o pedido do cliente 999 e com a exclusão do produto 1. Juntas, as chaves garantem que cada registro seja único e que os relacionamentos não fiquem "órfãos".
