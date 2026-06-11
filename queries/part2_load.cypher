// ==========================================
// 1. Створення констрейнтів (унікальних індексів)
// РОБИТИ ОБОВ'ЯЗКОВО ДО ЗАВАНТАЖЕННЯ ДАНИХ!
// ==========================================
CREATE CONSTRAINT user_id_unique IF NOT EXISTS FOR (u:User) REQUIRE u.userId IS UNIQUE;
CREATE CONSTRAINT movie_id_unique IF NOT EXISTS FOR (m:Movie) REQUIRE m.movieId IS UNIQUE;
CREATE CONSTRAINT genre_name_unique IF NOT EXISTS FOR (g:Genre) REQUIRE g.name IS UNIQUE;

// ==========================================
// 2. Завантаження вузлів
// ==========================================

// 2.1. Користувачі
LOAD CSV WITH HEADERS FROM 'file:///users.csv' AS row
MERGE (u:User {userId: toInteger(row.userId)})
ON CREATE SET 
    u.gender = row.gender, 
    u.age = toInteger(row.age), 
    u.occupation = toInteger(row.occupation);

// 2.2. Фільми та Жанри (одразу створюємо зв'язки між ними)
LOAD CSV WITH HEADERS FROM 'file:///movies.csv' AS row
MERGE (m:Movie {movieId: toInteger(row.movieId)})
ON CREATE SET 
    // Вирізаємо рік з кінця рядка (наприклад, з "Toy Story (1995)")
    m.title = trim(substring(row.title, 0, size(row.title)-7)),
    m.year = toInteger(substring(row.title, size(row.title)-5, 4))
WITH m, row
// Розбиваємо рядок жанрів "Action|Adventure|Comedy" на масив і проходимося по кожному
UNWIND split(row.genres, '|') AS genreName
MERGE (g:Genre {name: genreName})
MERGE (m)-[:HAS_GENRE]->(g);

// ==========================================
// 3. Завантаження ребер (Оцінки)
// ==========================================

CALL apoc.periodic.iterate(
  "LOAD CSV WITH HEADERS FROM 'file:///ratings.csv' AS row RETURN row",
  "MATCH (u:User {userId: toInteger(row.userId)})
   MATCH (m:Movie {movieId: toInteger(row.movieId)})
   MERGE (u)-[r:RATED]->(m)
   ON CREATE SET 
       r.rating = toInteger(row.rating), 
       r.timestamp = toInteger(row.timestamp)",
  {batchSize: 10000, parallel: false}
);