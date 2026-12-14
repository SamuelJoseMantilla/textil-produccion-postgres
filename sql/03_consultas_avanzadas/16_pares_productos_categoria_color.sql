-- =====================================================================
--  3.16  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Identifique pares de productos distintos de la misma categoría y color,
--              sin repetir pares.
-- Explicación: Autojoin de productos con la condición p1.codigo < p2.codigo (código
--              único): evita emparejar un producto consigo mismo y evita repetir (A,B)
--              como (B,A).
-- Prueba:      Con los datos de prueba → Un par: PRD-001 y PRD-002 (Camisetas, Blanco).
-- ---------------------------------------------------------------------
SELECT p1.codigo AS producto_1, p1.nombre AS nombre_1, t1.codigo AS talla_1,
       p2.codigo AS producto_2, p2.nombre AS nombre_2, t2.codigo AS talla_2,
       c.nombre  AS categoria,
       co.nombre AS color
FROM productos p1
JOIN productos p2
     ON p2.categoria_id = p1.categoria_id
    AND p2.color_id     = p1.color_id
    AND p1.codigo < p2.codigo
JOIN categorias_producto c  ON c.id  = p1.categoria_id
JOIN colores             co ON co.id = p1.color_id
JOIN tallas t1 ON t1.id = p1.talla_id
JOIN tallas t2 ON t2.id = p2.talla_id
ORDER BY p1.codigo, p2.codigo;
