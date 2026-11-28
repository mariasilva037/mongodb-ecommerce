// =====================================================================
// Parte 2 - Mini Projeto: Índices e Consultas
//
// Execute antes o script 01_insercao.js. Depois:
//   mongosh --file scripts/02_indices_consultas.js
// =====================================================================

db = db.getSiblingDB("e-commerce_db"); // equivale a: use e-commerce_db

// ---------------------------------------------------------------------
// 1) Índice simples em campo de alta consulta (preço)
// ---------------------------------------------------------------------
print("\n== Índice simples em preco ==");
printjson(db.produtos.createIndex({ preco: 1 }));

// ---------------------------------------------------------------------
// 2) Índice de texto (apenas UM por coleção): título + descrição.
//    default_language "portuguese" ativa o stemming em português
//    (ex.: "camisetas" encontra "camiseta").
// ---------------------------------------------------------------------
print("\n== Índice de texto em titulo + descricao ==");
printjson(
  db.produtos.createIndex(
    { titulo: "text", descricao: "text" },
    { default_language: "portuguese", name: "idx_texto_titulo_descricao" }
  )
);

print("\n== Índices existentes na coleção ==");
printjson(db.produtos.getIndexes());

// ---------------------------------------------------------------------
// 3) Consultas
// ---------------------------------------------------------------------

// Consulta 1 - Operadores de comparação ($gte / $lte):
// produtos com preço entre R$ 100 e R$ 2.000, do mais barato ao mais caro
print("\n== Consulta 1: preço entre 100 e 2000 ==");
printjson(
  db.produtos
    .find(
      { preco: { $gte: 100, $lte: 2000 } },
      { titulo: 1, preco: 1, _id: 0 }
    )
    .sort({ preco: 1 })
    .toArray()
);

// Consulta 2 - Valor dentro de um array:
// produtos que possuem a tag "promoção"
print("\n== Consulta 2: tag 'promoção' ==");
printjson(
  db.produtos
    .find({ tags: "promoção" }, { titulo: 1, tags: 1, preco: 1, _id: 0 })
    .toArray()
);

// Consulta 3 - Busca textual usando o índice de texto:
// ordena por relevância (textScore)
print("\n== Consulta 3: busca textual por 'camiseta algodão' ==");
printjson(
  db.produtos
    .find(
      { $text: { $search: "camiseta algodão" } },
      { titulo: 1, score: { $meta: "textScore" }, _id: 0 }
    )
    .sort({ score: { $meta: "textScore" } })
    .toArray()
);

// Consulta extra - Subdocumento com notação de ponto:
// produtos fabricados no Brasil
print("\n== Consulta extra: fabricante.pais = Brasil ==");
printjson(
  db.produtos
    .find({ "fabricante.pais": "Brasil" }, { titulo: 1, fabricante: 1, _id: 0 })
    .toArray()
);

// Consulta extra - $regex para busca parcial, sem diferenciar maiúsculas
// (não usa o índice de texto; útil para trechos de palavras)
print("\n== Consulta extra: $regex 'fone' (case-insensitive) ==");
printjson(
  db.produtos
    .find({ titulo: { $regex: "fone", $options: "i" } }, { titulo: 1, _id: 0 })
    .toArray()
);
