// ==========================================
// 5.1. PageRank на графі фільмів
// ==========================================

// Крок 1: матеріалізуємо ребра фільм-фільм через спільних користувачів
MATCH (m1:Movie)<-[r1:RATED]-(u:User)-[r2:RATED]->(m2:Movie)
WHERE r1.rating >= 4 AND r2.rating >= 4 AND id(m1) < id(m2)
WITH m1, m2, count(u) AS weight
WHERE size([(m1)<-[:RATED]-() | 1]) > 20
  AND size([(m2)<-[:RATED]-() | 1]) > 20
WITH m1, m2, weight
ORDER BY weight DESC
LIMIT 50000
MERGE (m1)-[co:CO_RATED]-(m2)
SET co.weight = weight;

// Крок 2: створюємо проєкцію на основі матеріалізованих ребер
CALL gds.graph.project(
  'movieGraph',
  'Movie',
  { CO_RATED: { orientation: 'UNDIRECTED', properties: 'weight' } }
)
YIELD graphName, nodeCount, relationshipCount;

// Крок 3: Запуск алгоритму PageRank
CALL gds.pageRank.stream('movieGraph', {
  relationshipWeightProperty: 'weight'
})
YIELD nodeId, score
WITH gds.util.asNode(nodeId) AS movie, score
RETURN movie.title AS MovieTitle, score AS PageRankScore
ORDER BY score DESC
LIMIT 10;

// Крок 4: видаляємо проєкцію та тимчасові ребра
CALL gds.graph.drop('movieGraph');
MATCH ()-[co:CO_RATED]-() DELETE co;


// ==========================================
// 5.2. Виявлення спільнот (Louvain)
// ==========================================

// Крок 1: матеріалізуємо ребра користувач-користувач через спільні фільми
MATCH (u1:User)-[r1:RATED]->(m:Movie)<-[r2:RATED]-(u2:User)
WHERE r1.rating = 4 AND r2.rating = 4 AND id(u1) < id(u2)
WITH u1, u2, count(m) AS weight
WITH u1, u2, weight
ORDER BY weight DESC
LIMIT 50000
MERGE (u1)-[sim:SIMILAR]-(u2)
SET sim.weight = weight;

// Крок 2: створюємо проєкцію
CALL gds.graph.project(
  'userSimilarity',
  'User',
  { SIMILAR: { orientation: 'UNDIRECTED', properties: 'weight' } }
)
YIELD graphName, nodeCount, relationshipCount;


// Крок 3: Запуск Louvain (записуємо communityId у вузли в базі даних)
CALL gds.louvain.write('userSimilarity', {
  relationshipWeightProperty: 'weight',
  writeProperty: 'communityId'
})
YIELD communityCount, modularity;

// Крок 4.1: Виводимо 10 найбільших кластерів
MATCH (u:User)
WHERE u.communityId IS NOT NULL
RETURN u.communityId AS ClusterID, count(u) AS UsersCount
ORDER BY UsersCount DESC
LIMIT 10;

// Крок 4.2: Аналіз смаків кластерів (топ-3 жанри для кожного з топ-10 кластерів)
MATCH (u:User)-[r:RATED]->(:Movie)-[:HAS_GENRE]->(g:Genre)
WHERE u.communityId IS NOT NULL AND r.rating >= 4
WITH u.communityId AS ClusterID, g.name AS Genre, count(r) AS GenreCount
ORDER BY ClusterID, GenreCount DESC
WITH ClusterID, collect(Genre)[0..3] AS Top3Genres, sum(GenreCount) AS TotalHighRatings
ORDER BY TotalHighRatings DESC
LIMIT 10
RETURN ClusterID, Top3Genres, TotalHighRatings;

// Проєкція потрібна та сама, що і для Louvain — пересотворіть, якщо видалили
MATCH (u1:User)-[r1:RATED]->(m:Movie)<-[r2:RATED]-(u2:User)
WHERE r1.rating >= 4 AND r2.rating >= 4 AND id(u1) < id(u2)
WITH u1, u2, count(m) AS weight
WITH u1, u2, weight
ORDER BY weight DESC
LIMIT 50000
MERGE (u1)-[sim:SIMILAR]-(u2)
SET sim.weight = weight;

CALL gds.graph.project(
  'userGraph',
  'User',
  { SIMILAR: { orientation: 'UNDIRECTED', properties: 'weight' } }
)
YIELD graphName, nodeCount, relationshipCount;


// ==========================================
// 5.3. Найкоротший шлях (Dijkstra)
// ==========================================


// Крок 3: Запуск Dijkstra між двома випадковими користувачами (наприклад, 1 та 500)
MATCH (source:User {userId: 1}), (target:User {userId: 500})
CALL gds.shortestPath.dijkstra.stream('userGraph', {
    sourceNode: source,
    targetNode: target
    // Ми не використовуємо relationshipWeightProperty, тому шукаємо шлях 
    // за найменшою кількістю кроків (хопів), ігноруючи вагу (similarity)
})
YIELD index, sourceNode, targetNode, totalCost, nodeIds, path
RETURN
    gds.util.asNode(sourceNode).userId AS SourceUser,
    gds.util.asNode(targetNode).userId AS TargetUser,
    totalCost AS HopsCount,
    [nodeId IN nodeIds | gds.util.asNode(nodeId).userId] AS PathOfUsers;

// [Крок 4 (drop) з умови]
CALL gds.graph.drop('userGraph');