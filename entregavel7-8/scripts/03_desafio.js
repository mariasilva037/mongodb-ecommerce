// =====================================================================
// Parte 3 - Desafio: $elemMatch e explain("executionStats")
//
// Execute após os scripts 01 e 02:
//   mongosh --file scripts/03_desafio.js
// =====================================================================

db = db.getSiblingDB("e-commerce_db"); // equivale a: use e-commerce_db

// ---------------------------------------------------------------------
// 1) $elemMatch: produto com UMA variação de tamanho "M" e cor "Azul"
//    (e com estoque disponível) dentro do array "variacoes".
// ---------------------------------------------------------------------
print("\n== $elemMatch: variação M + Azul + estoque > 0 ==");
printjson(
  db.produtos
    .find(
      {
        variacoes: {
          $elemMatch: { tamanho: "M", cor: "Azul", estoque: { $gt: 0 } }
        }
      },
      { titulo: 1, variacoes: 1, _id: 0 }
    )
    .toArray()
);
// Resultado esperado: apenas "Camiseta Básica de Algodão".

// ---------------------------------------------------------------------
// Por que o $elemMatch é necessário?
// Sem ele, as condições podem ser satisfeitas por ELEMENTOS DIFERENTES
// do array. Aqui a "Camiseta Estampada Rock" aparece indevidamente,
// pois tem uma variação M (Preto) e outra variação Azul (G).
// ---------------------------------------------------------------------
print("\n== SEM $elemMatch (resultado incorreto) ==");
printjson(
  db.produtos
    .find(
      { "variacoes.tamanho": "M", "variacoes.cor": "Azul" },
      { titulo: 1, _id: 0 }
    )
    .toArray()
);
// Resultado: 2 produtos (a Estampada Rock não deveria estar aqui).

// ---------------------------------------------------------------------
// BÔNUS: explain("executionStats") para comprovar o uso do índice
//        criado na Parte 2 (índice em preco).
// ---------------------------------------------------------------------
const plano = db.produtos
  .find({ preco: { $gte: 100, $lte: 2000 } })
  .explain("executionStats");

const stats = plano.executionStats;

// Descobre o estágio de entrada do plano vencedor (IXSCAN ou COLLSCAN)
function estagioEntrada(stage) {
  return stage.inputStage ? estagioEntrada(stage.inputStage) : stage;
}
const entrada = estagioEntrada(plano.queryPlanner.winningPlan);

print("\n== explain('executionStats') - consulta por faixa de preço ==");
print("Estágio de entrada      : " + entrada.stage + "  (esperado: IXSCAN)");
print("Índice utilizado        : " + entrada.indexName);
print("nReturned               : " + stats.nReturned);
print("totalKeysExamined       : " + stats.totalKeysExamined + "  (> 0 prova o uso do índice)");
print("totalDocsExamined       : " + stats.totalDocsExamined);
print("executionTimeMillis     : " + stats.executionTimeMillis);

// Para comparação: forçando varredura completa da coleção (COLLSCAN)
const planoSemIndice = db.produtos
  .find({ preco: { $gte: 100, $lte: 2000 } })
  .hint({ $natural: 1 })
  .explain("executionStats");

print("\n== Comparação: SEM índice (hint $natural) ==");
print("totalKeysExamined       : " + planoSemIndice.executionStats.totalKeysExamined + "  (0 = nenhum índice usado)");
print("totalDocsExamined       : " + planoSemIndice.executionStats.totalDocsExamined);
