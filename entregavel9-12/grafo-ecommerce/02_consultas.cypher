// =====================================================================
// Partes 2 e 3 - Consultas Cypher (execute antes o 01_modelo_insercao.cypher)
//
//   cypher-shell -u neo4j -p <senha> -f grafo/02_consultas.cypher
// =====================================================================

// ---------------------------------------------------------------------
// Visualizar o grafo inteiro (no Neo4j Browser aparece como desenho)
// ---------------------------------------------------------------------
MATCH (n)-[r]->(m) RETURN n, r, m;

// ---------------------------------------------------------------------
// PARTE 2 - Amigos de amigos que compraram o Produto X
// Pergunta: quais amigos de amigos da Ana compraram o "Notebook Gamer"?
//
// - (eu)-[:AMIGO_DE]-(amigo)-[:AMIGO_DE]-(fof): dois saltos de amizade.
//   Sem a seta, o Cypher aceita a relação nos dois sentidos.
// - fof <> eu: não recomendar a própria pessoa.
// - NOT (eu)-[:AMIGO_DE]-(fof): exclui quem já é amigo direto (Bruno).
// Resultado esperado: Diego (via Bruno) e Elisa (via Carla).
// ---------------------------------------------------------------------
MATCH (eu:Usuario {nome: "Ana"})-[:AMIGO_DE]-(amigo:Usuario)-[:AMIGO_DE]-(fof:Usuario),
      (fof)-[:COMPROU]->(p:Produto {nome: "Notebook Gamer"})
WHERE fof <> eu
  AND NOT (eu)-[:AMIGO_DE]-(fof)
RETURN DISTINCT fof.nome AS amigo_de_amigo,
       collect(DISTINCT amigo.nome) AS por_meio_de,
       p.nome AS produto;

// ---------------------------------------------------------------------
// PARTE 3 - Quem comprou o mesmo que você também comprou Y
// Para a Ana: encontra outros usuários que compraram algum produto que
// ela também comprou e sugere os demais produtos deles que ela ainda
// não tem, ordenados por quantos usuários compraram.
// Resultado esperado: Notebook Gamer (2), Mouse Gamer (1), Teclado Mecânico (1).
// ---------------------------------------------------------------------
MATCH (eu:Usuario {nome: "Ana"})-[:COMPROU]->(:Produto)<-[:COMPROU]-(outro:Usuario),
      (outro)-[:COMPROU]->(recomendado:Produto)
WHERE outro <> eu
  AND NOT (eu)-[:COMPROU]->(recomendado)
RETURN recomendado.nome AS produto_recomendado,
       count(DISTINCT outro) AS compraram_tambem
ORDER BY compraram_tambem DESC, produto_recomendado;
