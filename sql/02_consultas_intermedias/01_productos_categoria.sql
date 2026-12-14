-- =====================================================================
--  2.1  Consultas SQL intermedias
-- =====================================================================
-- Enunciado:   Consulte los productos mostrando su categoría.
-- Explicación: INNER JOIN entre productos y categorias_producto (todo producto tiene
--              categoría por FK NOT NULL). Se añaden talla y color desde sus catálogos.
-- Prueba:      Con los datos de prueba → 7 productos con su categoría, talla y color.
-- ---------------------------------------------------------------------
SELECT p.codigo,
       p.nombre      AS producto,
       c.nombre      AS categoria,
       t.codigo      AS talla,
       co.nombre     AS color,
       p.estado
FROM productos p
JOIN categorias_producto c ON c.id = p.categoria_id
JOIN tallas  t  ON t.id  = p.talla_id
JOIN colores co ON co.id = p.color_id
ORDER BY c.nombre, p.codigo;
