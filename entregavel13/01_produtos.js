// =====================================================================
// Contexto ESTOQUE (MongoDB) - Parte 2
// Foco: flexibilidade de esquema. Cada produto tem especificações
// diferentes (celular x camiseta x capinha) na mesma coleção, sem
// tabelas extras nem JOINs.
//
// Como executar:  mongosh --file estoque/01_produtos.js
// (ou cole o conteúdo no shell do Compass)
// =====================================================================

// Equivale a: use erp_estoque
db = db.getSiblingDB("erp_estoque");

db.produtos.drop();

db.produtos.insertMany([
  {
    sku: "CEL-001",
    nome: "Smartphone Galaxy A54",
    categoria: "Celulares",
    quantidade: 30,
    localizacao: { deposito: "SLZ-01", corredor: "A", prateleira: 3 },
    // atributos específicos de um celular
    especificacoes: {
      tela_polegadas: 6.4,
      bateria_mah: 5000,
      memoria_gb: 128,
      camera_mp: 50,
      cores: ["Grafite", "Verde"]
    }
  },
  {
    sku: "CAM-010",
    nome: "Camiseta Básica de Algodão",
    categoria: "Vestuário",
    quantidade: 45,
    localizacao: { deposito: "SLZ-02", corredor: "C", prateleira: 1 },
    // atributos específicos de uma camiseta (nada em comum com o celular)
    especificacoes: {
      material: "100% algodão",
      genero: "Unissex",
      variacoes: [
        { tamanho: "P", cor: "Branco", quantidade: 20 },
        { tamanho: "M", cor: "Azul", quantidade: 25 }
      ]
    }
  },
  {
    sku: "CAP-005",
    nome: "Capinha Transparente",
    categoria: "Acessórios",
    quantidade: 120,
    localizacao: { deposito: "SLZ-01", corredor: "B", prateleira: 2 },
    // apenas 2 atributos
    especificacoes: { cor: "Transparente", modelo_compativel: "Galaxy A54" }
  }
]);

print("Produtos inseridos: " + db.produtos.countDocuments());

// ---------------------------------------------------------------------
// Consultas que comprovam a viabilidade
// ---------------------------------------------------------------------

// 1) Documentos de tipos diferentes convivem na mesma coleção
print("\n== Todos os produtos (SKU, nome, especificações) ==");
printjson(
  db.produtos.find({}, { _id: 0, sku: 1, nome: 1, especificacoes: 1 }).toArray()
);

// 2) Consulta em atributo que só existe em celulares (notação de ponto)
print("\n== Celulares com bateria >= 4000 mAh ==");
printjson(
  db.produtos
    .find({ "especificacoes.bateria_mah": { $gte: 4000 } }, { _id: 0, sku: 1, nome: 1 })
    .toArray()
);

// 3) Baixa de estoque quando uma venda é finalizada (consumida do evento de Vendas).
//    O filtro quantidade >= 2 garante que não fica negativo; o $inc é atômico.
print("\n== Baixa de 2 unidades do CEL-001 ==");
printjson(
  db.produtos.updateOne(
    { sku: "CEL-001", quantidade: { $gte: 2 } },
    { $inc: { quantidade: -2 } }
  )
);
// matchedCount 1 = baixa feita; matchedCount 0 = estoque insuficiente.

print("\n== Quantidade atual do CEL-001 (esperado: 28) ==");
printjson(db.produtos.findOne({ sku: "CEL-001" }, { _id: 0, sku: 1, quantidade: 1 }));
