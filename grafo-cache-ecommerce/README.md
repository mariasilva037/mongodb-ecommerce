# Grafo de Recomendações (Neo4j) e Cache de Carrinho (Redis)

Entregável de Banco de Dados – bancos NoSQL especializados.

**Integrantes:** Maria Eduarda Soares da Silva
## Visão geral

O projeto tem duas partes:

1. **Grafo (Neo4j / Cypher):** sistema de recomendações com usuários, produtos e as conexões entre eles.
2. **Cache (Redis):** estrutura de chaves para o carrinho de compras, com expiração (TTL) e invalidação no checkout.

## Estrutura do repositório

```
.
├── README.md
├── grafo/
│   ├── 01_modelo_insercao.cypher   # Parte 1: nós e relacionamentos
│   └── 02_consultas.cypher         # Partes 2 e 3: consultas de recomendação
└── cache/
    ├── 01_estrutura_chaves.txt     # Parte 1: key design do carrinho
    └── 02_operacoes.redis          # Partes 2 e 3: comandos Redis
```

## Como executar

**Grafo** (Neo4j instalado ou Neo4j Aura / Desktop):

```bash
cypher-shell -u neo4j -p <senha> -f grafo/01_modelo_insercao.cypher
cypher-shell -u neo4j -p <senha> -f grafo/02_consultas.cypher
```

Também é possível colar os comandos no Neo4j Browser, um bloco por vez.

**Cache** (Redis):

```bash
redis-cli
# e rode os comandos de cache/02_operacoes.redis um a um
```

## Modelo do grafo

- **Nós:** `Usuario {id, nome}` e `Produto {id, nome, categoria, preco}`
- **Relacionamentos:** `(:Usuario)-[:AMIGO_DE]->(:Usuario)` e `(:Usuario)-[:COMPROU]->(:Produto)`

Nas consultas de amizade a direção da seta é ignorada (`-[:AMIGO_DE]-`), pois a amizade vale nos dois sentidos.

### Consultas

- **Parte 2 – amigos de amigos que compraram o Produto X:** dois saltos por `AMIGO_DE`, excluindo a própria pessoa e quem já é amigo direto, e depois `COMPROU` para o produto desejado.
- **Parte 3 – quem comprou o mesmo que você também comprou Y:** encontra usuários que compraram o mesmo produto, coleta os outros produtos deles que a pessoa ainda não comprou e ordena pelos mais frequentes.

## Cache do carrinho (Redis)

- **Chaves:** `cart:user:{id}` (usuário logado) e `cart:session:{id}` (visitante).
- **Estrutura:** Hash, com campo `product:{id}` e valor igual à quantidade.
- **TTL:** 86400 s (24 horas), renovado a cada alteração.
- **Checkout:** `DEL cart:user:{id}` depois que o pedido é gravado no banco principal.

Mais detalhes em `cache/01_estrutura_chaves.txt`.

## Parte 4 – Reflexão

**Por que um banco de grafos é mais eficiente que SQL com JOINs para "amigos de amigos"?**

No modelo relacional, as amizades ficam em uma tabela de ligação e cada salto exige um `JOIN` com ela mesma. Para amigos de amigos são 2 JOINs, para um terceiro nível são 3, e assim por diante. O banco precisa procurar as linhas correspondentes usando índices, e o custo cresce rapidamente com o tamanho das tabelas e com a quantidade de saltos.

No grafo, cada nó guarda ligações diretas para os seus vizinhos. Para percorrer as conexões, o banco apenas segue esses ponteiros, partindo do nó inicial, sem consultar índices ou juntar tabelas. O custo depende de quantas conexões são visitadas a partir da pessoa, e não do tamanho total do banco. Além disso, a consulta em Cypher descreve o caminho de forma visual, `(eu)-[:AMIGO_DE]-(amigo)-[:AMIGO_DE]-(fof)`, e fica bem mais simples que a consulta SQL equivalente.

**Por que usar Redis para o carrinho em vez de salvar direto no banco principal?**

O carrinho é lido e alterado o tempo todo (cada item adicionado, removido ou alterado) e a maior parte dessas informações é temporária. O Redis guarda os dados em memória, então responde em microssegundos, o que deixa a experiência do usuário mais rápida. Ele também alivia o banco principal, que fica livre para os dados que precisam ser permanentes, como os pedidos. Por fim, o TTL apaga sozinho os carrinhos abandonados, sem precisar de rotinas de limpeza. Quando o usuário finaliza a compra, o pedido é gravado no banco principal e a chave do carrinho é removida com `DEL`.
