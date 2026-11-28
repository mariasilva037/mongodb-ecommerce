// =====================================================================
// Parte 1 - Modelo de Grafo (Neo4j / Cypher): nós e relacionamentos
//
// Modelo:
//   (:Usuario {id, nome})   -[:AMIGO_DE]->  (:Usuario)
//   (:Usuario)              -[:COMPROU]->   (:Produto {id, nome, categoria, preco})
//
// Como executar (na raiz do repositório):
//   cypher-shell -u neo4j -p <senha> -f grafo/01_modelo_insercao.cypher
// Ou cole os comandos no Neo4j Browser (um bloco de cada vez).
// =====================================================================

// Limpa o banco para poder rodar o script várias vezes
MATCH (n) DETACH DELETE n;

// Restrições: garantem que não existam dois nós com o mesmo id
CREATE CONSTRAINT usuario_id IF NOT EXISTS FOR (u:Usuario) REQUIRE u.id IS UNIQUE;
CREATE CONSTRAINT produto_id IF NOT EXISTS FOR (p:Produto) REQUIRE p.id IS UNIQUE;

// ---------------------------------------------------------------------
// Nós do tipo Usuario
// ---------------------------------------------------------------------
CREATE
  (:Usuario {id: 1, nome: "Ana"}),
  (:Usuario {id: 2, nome: "Bruno"}),
  (:Usuario {id: 3, nome: "Carla"}),
  (:Usuario {id: 4, nome: "Diego"}),
  (:Usuario {id: 5, nome: "Elisa"}),
  (:Usuario {id: 6, nome: "Fabio"});

// ---------------------------------------------------------------------
// Nós do tipo Produto
// ---------------------------------------------------------------------
CREATE
  (:Produto {id: "P1", nome: "Notebook Gamer", categoria: "Informática", preco: 4599.90}),
  (:Produto {id: "P2", nome: "Mouse Gamer", categoria: "Informática", preco: 149.90}),
  (:Produto {id: "P3", nome: "Fone Bluetooth", categoria: "Áudio", preco: 249.90}),
  (:Produto {id: "P4", nome: "Teclado Mecânico", categoria: "Informática", preco: 329.90}),
  (:Produto {id: "P5", nome: "Cafeteira Elétrica", categoria: "Casa e Cozinha", preco: 189.90});

// ---------------------------------------------------------------------
// Relacionamentos AMIGO_DE
// A seta tem direção (quem "adicionou" quem). Nas consultas vamos
// ignorar a direção, pois amizade vale nos dois sentidos.
// ---------------------------------------------------------------------
UNWIND [
  ["Ana", "Bruno"],
  ["Ana", "Carla"],
  ["Bruno", "Diego"],
  ["Carla", "Elisa"],
  ["Elisa", "Fabio"]
] AS par
MATCH (a:Usuario {nome: par[0]}), (b:Usuario {nome: par[1]})
CREATE (a)-[:AMIGO_DE]->(b);

// ---------------------------------------------------------------------
// Relacionamentos COMPROU (usuário -> produto)
// ---------------------------------------------------------------------
UNWIND [
  ["Ana", "P3"],
  ["Bruno", "P1"], ["Bruno", "P3"], ["Bruno", "P2"],
  ["Carla", "P5"],
  ["Diego", "P1"], ["Diego", "P2"],
  ["Elisa", "P1"], ["Elisa", "P3"], ["Elisa", "P4"],
  ["Fabio", "P1"], ["Fabio", "P4"]
] AS compra
MATCH (u:Usuario {nome: compra[0]}), (p:Produto {id: compra[1]})
CREATE (u)-[:COMPROU]->(p);

// Conferência: deve retornar 6 usuários, 5 produtos, 5 AMIGO_DE e 12 COMPROU
MATCH (u:Usuario) RETURN count(u) AS usuarios;
MATCH (p:Produto) RETURN count(p) AS produtos;
MATCH ()-[r:AMIGO_DE]->() RETURN count(r) AS amizades;
MATCH ()-[r:COMPROU]->() RETURN count(r) AS compras;
