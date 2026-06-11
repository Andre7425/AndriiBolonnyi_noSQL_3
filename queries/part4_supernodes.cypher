// ==========================================
// ВИЯВЛЕННЯ СУПЕРВУЗЛІВ
// ==========================================

// Запит 1. Знайти топ-10 вузлів з найбільшою кількістю будь-яких зв'язків у всьому графі.
// Використовуємо функцію size((n)--()), яка працює миттєво (O(1)), 
// оскільки Neo4j зберігає кількість зв'язків у метаданих вузла.
MATCH (n)
WITH n, labels(n)[0] AS NodeType, size((n)--()) AS Degree
ORDER BY Degree DESC
LIMIT 10
RETURN NodeType, 
       COALESCE(n.title, n.name, toString(n.userId)) AS NodeName, 
       Degree;

// Запит 2. Деталізація: топ-5 найпопулярніших фільмів (найбільше вхідних оцінок)
MATCH (m:Movie)
RETURN m.title AS Movie, size((m)<-[:RATED]-()) AS Degree
ORDER BY Degree DESC LIMIT 5;

// Запит 3. Деталізація: топ-5 найактивніших користувачів (найбільше вихідних оцінок)
MATCH (u:User)
RETURN u.userId AS UserID, size((u)-[:RATED]->()) AS Degree
ORDER BY Degree DESC LIMIT 5;

// Запит 4. Деталізація: кількість фільмів, прив'язаних до кожного жанру
MATCH (g:Genre)
RETURN g.name AS Genre, size((g)<-[:HAS_GENRE]-()) AS Degree
ORDER BY Degree DESC LIMIT 5;