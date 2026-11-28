// =====================================================================
// Parte 1 - Manipulação e Inserção de Dados
// Banco: e-commerce_db | Coleção principal: produtos
//
// Como executar (na raiz do repositório):
//   mongosh --file scripts/01_insercao.js
//
// Obs.: em scripts .js o comando "use e-commerce_db" não funciona,
// por isso usamos db.getSiblingDB(), que equivale a ele.
// =====================================================================

// Equivalente a: use e-commerce_db
db = db.getSiblingDB("e-commerce_db");

// Começa do zero a cada execução (permite rodar o script várias vezes)
db.produtos.drop();
db.avaliacoes.drop();

// A coleção "produtos" é criada automaticamente no primeiro insert.
// Cada documento tem:
//   - arrays: tags (strings) e variacoes (array de subdocumentos)
//   - subdocumento: fabricante { nome, pais }
const resultado = db.produtos.insertMany([
  {
    titulo: "Notebook Gamer Nitro 15",
    descricao: "Notebook com processador de última geração, placa de vídeo dedicada e tela de 144Hz.",
    categoria: "Informática",
    preco: 4599.9,
    estoque_total: 12,
    tags: ["eletrônicos", "notebook", "gamer", "promoção"],
    fabricante: { nome: "Acer", pais: "Taiwan" },
    variacoes: [
      { cor: "Preto", armazenamento_gb: 512, estoque: 8 },
      { cor: "Preto", armazenamento_gb: 1024, estoque: 4 }
    ],
    data_cadastro: new Date("2026-09-10")
  },
  {
    titulo: "Smartphone Galaxy A54",
    descricao: "Smartphone com tela AMOLED de 6,4 polegadas, câmera de 50MP e bateria de longa duração.",
    categoria: "Celulares",
    preco: 1899.0,
    estoque_total: 30,
    tags: ["eletrônicos", "smartphone", "promoção"],
    fabricante: { nome: "Samsung", pais: "Coreia do Sul" },
    variacoes: [
      { cor: "Grafite", armazenamento_gb: 128, estoque: 20 },
      { cor: "Verde", armazenamento_gb: 256, estoque: 10 }
    ],
    data_cadastro: new Date("2026-09-22")
  },
  {
    titulo: "Camiseta Básica de Algodão",
    descricao: "Camiseta de algodão macio, corte reto, ideal para o dia a dia.",
    categoria: "Vestuário",
    preco: 59.9,
    estoque_total: 45,
    tags: ["vestuário", "camiseta", "básico"],
    fabricante: { nome: "Hering", pais: "Brasil" },
    variacoes: [
      { tamanho: "P", cor: "Branco", estoque: 20 },
      { tamanho: "M", cor: "Azul", estoque: 15 },
      { tamanho: "G", cor: "Azul", estoque: 0 },
      { tamanho: "M", cor: "Preto", estoque: 10 }
    ],
    data_cadastro: new Date("2026-10-01")
  },
  {
    titulo: "Camiseta Estampada Rock",
    descricao: "Camiseta com estampa de banda de rock, 100% algodão.",
    categoria: "Vestuário",
    preco: 89.9,
    estoque_total: 18,
    tags: ["vestuário", "camiseta", "estampada", "promoção"],
    fabricante: { nome: "Riachuelo", pais: "Brasil" },
    variacoes: [
      // Repare: tem tamanho "M" e tem cor "Azul", mas em variações DIFERENTES.
      // Isso será útil para demonstrar o $elemMatch na Parte 3.
      { tamanho: "M", cor: "Preto", estoque: 8 },
      { tamanho: "G", cor: "Azul", estoque: 10 }
    ],
    data_cadastro: new Date("2026-10-05")
  },
  {
    titulo: "Fone de Ouvido Bluetooth",
    descricao: "Fone sem fio com cancelamento de ruído e até 30 horas de bateria.",
    categoria: "Áudio",
    preco: 249.9,
    estoque_total: 60,
    tags: ["eletrônicos", "áudio", "bluetooth", "promoção"],
    fabricante: { nome: "JBL", pais: "Estados Unidos" },
    variacoes: [
      { cor: "Preto", estoque: 40 },
      { cor: "Branco", estoque: 20 }
    ],
    data_cadastro: new Date("2026-10-12")
  },
  {
    titulo: "Cafeteira Elétrica 30 Xícaras",
    descricao: "Cafeteira elétrica com jarra de vidro e função manter aquecido.",
    categoria: "Casa e Cozinha",
    preco: 189.9,
    estoque_total: 25,
    tags: ["casa", "cozinha", "café"],
    fabricante: { nome: "Mondial", pais: "Brasil" },
    variacoes: [{ cor: "Preto", estoque: 25 }],
    data_cadastro: new Date("2026-10-20")
  }
]);

print("Produtos inseridos: " + Object.keys(resultado.insertedIds).length);

// ---------------------------------------------------------------------
// Exemplo de REFERENCING (usado na reflexão do README):
// avaliações ficam em outra coleção e apontam para o produto pelo _id.
// Assim o array de avaliações não cresce dentro do produto (limite de 16MB).
// ---------------------------------------------------------------------
db.avaliacoes.insertMany([
  {
    produto_id: resultado.insertedIds[0],
    autor: "Carlos M.",
    nota: 5,
    comentario: "Excelente desempenho nos jogos.",
    data: new Date("2026-10-15")
  },
  {
    produto_id: resultado.insertedIds[0],
    autor: "Ana P.",
    nota: 4,
    comentario: "Muito bom, mas esquenta um pouco.",
    data: new Date("2026-10-18")
  },
  {
    produto_id: resultado.insertedIds[4],
    autor: "Julia S.",
    nota: 5,
    comentario: "O cancelamento de ruído é ótimo.",
    data: new Date("2026-10-25")
  }
]);

print("Avaliações inseridas: " + db.avaliacoes.countDocuments());
print("Total de produtos na coleção: " + db.produtos.countDocuments());
