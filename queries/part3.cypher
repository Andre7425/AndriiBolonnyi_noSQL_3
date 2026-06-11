// ==========================================
// БАЗОВІ ЗАПИТИ
// ==========================================

// Запит 1. Знайти всі фільми жанру «Thriller» із середнім рейтингом вище 4.0
MATCH (m:Movie)-[:HAS_GENRE]->(g:Genre {name: 'Thriller'})
MATCH (u:User)-[r:RATED]->(m)
WITH m, avg(toFloat(r.rating)) AS avgRating
WHERE avgRating > 4.0
RETURN m.title AS MovieTitle, avgRating
ORDER BY avgRating DESC;

// Запит 2. Знайти користувачів, які поставили оцінку 5 більш ніж 50 фільмам
MATCH (u:User)-[r:RATED]->(:Movie)
WHERE r.rating = 5
WITH u, count(r) AS fiveStarCount
WHERE fiveStarCount > 50
RETURN u.userId AS UserID, fiveStarCount
ORDER BY fiveStarCount DESC;

// ==========================================
// ЗАПИТИ СЕРЕДНЬОГО РІВНЯ
// ==========================================

// Запит 3. Знайти фільми, які обидва користувачі (наприклад, userId=1 і userId=2) оцінили високо (рейтинг >= 4)
MATCH (u1:User {userId: 1})-[r1:RATED]->(m:Movie)<-[r2:RATED]-(u2:User {userId: 2})
WHERE r1.rating >= 4 AND r2.rating >= 4
RETURN m.title AS MovieTitle, r1.rating AS User1Rating, r2.rating AS User2Rating;

// Запит 4. Знайти жанри, чиї фільми стабільно отримують високі оцінки
MATCH (g:Genre)<-[:HAS_GENRE]-(:Movie)<-[r:RATED]-(:User)
WITH g.name AS Genre, avg(toFloat(r.rating)) AS AvgRating, count(r) AS TotalRatings
RETURN Genre, AvgRating, TotalRatings
ORDER BY AvgRating DESC;

// ==========================================
// СКЛАДНІ ЗАПИТИ
// ==========================================

// Запит 5. Колаборативна фільтрація (Рекомендація для користувача 1)
MATCH (target:User {userId: 1})-[r1:RATED]->(m:Movie)<-[r2:RATED]-(similar:User)
WHERE r1.rating >= 4 AND r2.rating >= 4
WITH target, similar, count(m) AS commonHighRatedMovies
ORDER BY commonHighRatedMovies DESC LIMIT 20 // Знаходимо 20 найближчих за смаками користувачів
MATCH (similar)-[r3:RATED]->(rec:Movie)
WHERE r3.rating >= 4
  AND NOT (target)-[:RATED]->(rec) // Фільтруємо ті, що цільовий користувач вже бачив
WITH rec, count(similar) AS recommendedBy, avg(toFloat(r3.rating)) AS expectedRating
RETURN rec.title AS Recommendation, recommendedBy AS SimilarUsersCount, expectedRating AS AvgRating
ORDER BY recommendedBy DESC, expectedRating DESC LIMIT 10;

// Запит 6. Найкоротший ланцюжок зв’язку між двома користувачами через спільні фільми (наприклад, між 1 та 100)
MATCH (u1:User {userId: 1}), (u2:User {userId: 100})
MATCH path = shortestPath((u1)-[:RATED*]-(u2))
RETURN path, length(path) AS PathLength;