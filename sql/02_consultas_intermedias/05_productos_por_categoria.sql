-- =====================================================================
--  2.5  Consultas SQL intermedias
-- =====================================================================
-- Enunciado:   Determine cuántos productos pertenecen a cada categoría, incluidas las
--              categorías sin productos.
-- Explicación: LEFT JOIN desde categorias_producto y COUNT(p.id): COUNT de una columna
--              ignora NULL, así las categorías sin productos dan 0 (COUNT(*) daría 1).
-- Prueba:      Con los datos de prueba → Camisetas 3, Pantalones 2, Uniformes 2,
--              Chaquetas 0.
-- ---------------------------------------------------------------------
SELECT c.nombre    AS categoria,
       COUNT(p.id) AS cantidad_productos
FROM categorias_producto c
LEFT JOIN productos p ON p.categoria_id = c.id
GROUP BY c.id, c.nombre
ORDER BY cantidad_productos DESC, c.nombre;
