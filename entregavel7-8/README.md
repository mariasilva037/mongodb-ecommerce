# Modelagem NoSQL com MongoDB – Catálogo de E-commerce

Entregável de Banco de Dados – Semanas 07 e 08.

**Integrantes:** Maria Eduarda Soares da Silva

## Visão geral

Modelagem de um catálogo de e-commerce no banco `e-commerce_db`, com a coleção principal `produtos` e uma coleção auxiliar `avaliacoes` (usada para demonstrar *referencing*).

Cada produto possui:

- **Arrays:** `tags` (lista de strings) e `variacoes` (lista de subdocumentos com tamanho, cor, armazenamento e estoque);
- **Subdocumento:** `fabricante` (`nome`, `pais`).

Exemplo de documento:

```js
{
  titulo: "Camiseta Básica de Algodão",
  descricao: "Camiseta de algodão macio, corte reto, ideal para o dia a dia.",
  categoria: "Vestuário",
  preco: 59.9,
  tags: ["vestuário", "camiseta", "básico"],
  fabricante: { nome: "Hering", pais: "Brasil" },
  variacoes: [
    { tamanho: "P", cor: "Branco", estoque: 20 },
    { tamanho: "M", cor: "Azul", estoque: 15 }
  ]
}
```

## Estrutura do repositório

```
.
├── README.md
└── scripts/
    ├── 01_insercao.js          # Parte 1: banco, coleções e insertMany
    ├── 02_indices_consultas.js # Parte 2: índices e consultas
    └── 03_desafio.js           # Parte 3: $elemMatch e explain (bônus)
```

## Como executar

Pré-requisito: MongoDB instalado (ou um cluster Atlas) e o `mongosh`.

```bash
mongosh --file scripts/01_insercao.js
mongosh --file scripts/02_indices_consultas.js
mongosh --file scripts/03_desafio.js
```

Para um servidor que não seja o local, informe a string de conexão antes do `--file`:
`mongosh "mongodb://usuario:senha@host:27017" --file scripts/01_insercao.js`.

> Os scripts usam `db = db.getSiblingDB("e-commerce_db")`, que equivale ao `use e-commerce_db` do shell interativo (o `use` não funciona dentro de arquivos executados com `--file`).
> O script 01 apaga e recria as coleções, então pode ser executado quantas vezes for preciso.

## O que cada parte demonstra

### Parte 1 – Inserção (`01_insercao.js`)
- Criação do banco `e-commerce_db` e da coleção `produtos`.
- `insertMany()` com 6 documentos, cada um com array e subdocumento.

### Parte 2 – Índices e consultas (`02_indices_consultas.js`)
- Índice simples: `db.produtos.createIndex({ preco: 1 })`.
- Índice de texto: `db.produtos.createIndex({ titulo: "text", descricao: "text" })`.
- Consulta 1 (comparação): `find({ preco: { $gte: 100, $lte: 2000 } })`.
- Consulta 2 (valor em array): `find({ tags: "promoção" })`.
- Consulta 3 (índice de texto): `find({ $text: { $search: "camiseta algodão" } })`.
- Extras: busca em subdocumento (`"fabricante.pais"`) e `$regex` para busca parcial sem diferenciar maiúsculas.

### Parte 3 – Desafio (`03_desafio.js`)
- `$elemMatch` para achar produtos com **uma mesma variação** de tamanho `M` e cor `Azul` com estoque. O script também mostra a consulta *sem* `$elemMatch`, que retorna um produto incorreto, pois as condições são satisfeitas por elementos diferentes do array.
- **Bônus:** `explain("executionStats")` na consulta por preço, exibindo o estágio `IXSCAN`, o nome do índice e `totalKeysExamined > 0`, em comparação com uma varredura completa (`COLLSCAN`, `totalKeysExamined = 0`).

> Observação: com poucos documentos, a diferença de tempo é imperceptível. O que comprova o uso do índice é o estágio `IXSCAN` e o valor de `totalKeysExamined`.

## Parte 4 – Reflexão: Embedding vs Referencing

**Qual é a principal diferença de arquitetura?**

No **embedding** (incorporação), os dados relacionados ficam *dentro do mesmo documento*, como um subdocumento ou um array de subdocumentos. Uma única leitura traz tudo, sem precisar de `JOIN` ou de uma segunda consulta, e a atualização do documento é atômica. Como contrapartida, o documento fica maior, os dados podem ser duplicados e há o limite de 16 MB por documento.

No **referencing** (referência), os dados ficam em *coleções separadas* e um documento guarda apenas o `_id` do outro (como a chave estrangeira do modelo relacional). Isso evita duplicação e mantém os documentos pequenos, mas exige mais de uma consulta ou um `$lookup` para juntar as informações.

**Quando usar cada um neste projeto?**

| Abordagem | Onde usamos | Por quê |
|---|---|---|
| **Embedding** | `fabricante` e `variacoes` dentro de `produtos` | São dados lidos junto com o produto na página de detalhe, mudam pouco e a quantidade é pequena e limitada. Uma só leitura monta a página inteira. |
| **Referencing** | `avaliacoes` em coleção própria, com `produto_id` | Um produto popular pode acumular milhares de avaliações, o que faria o array crescer indefinidamente (risco de estourar os 16 MB). As avaliações também são inseridas o tempo todo e podem ser paginadas e consultadas de forma independente. |

**Regra prática:**

- Use **embedding** quando os dados são lidos juntos, mudam pouco e têm tamanho limitado (endereço de entrega, fabricante, variações do produto, itens de um pedido).
- Use **referencing** quando os dados crescem sem limite (comentários, avaliações, histórico), mudam com frequência ou são compartilhados por muitos documentos em relacionamentos muitos-para-muitos (ex.: categorias ou autores reutilizados), pois assim um dado é atualizado em um só lugar, sem duplicação.

## Boas práticas aplicadas

- Evitamos arrays de crescimento infinito dentro de `produtos` (avaliações ficam em outra coleção).
- Há um único índice de texto na coleção, cobrindo `titulo` e `descricao`.
- Filtros comuns de `find` diferenciam maiúsculas de minúsculas; para busca parcial sem essa distinção usamos `$regex` com a opção `i`.
