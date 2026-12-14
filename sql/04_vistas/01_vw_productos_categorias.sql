-- =====================================================================
--  4.1  Vistas y vistas materializadas
-- =====================================================================
-- Enunciado:   Cree una vista vw_productos_categorias con los productos y sus
--              categorías.
-- Explicación: Vista simple sobre productos y sus catálogos. Se exponen los ids para
--              poder filtrar o unir desde otras consultas.
-- Prueba:      Con los datos de prueba → 7 filas.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_productos_categorias AS
SELECT p.id          AS producto_id,
       p.codigo,
       p.nombre      AS producto,
       p.descripcion,
       c.id          AS categoria_id,
       c.nombre      AS categoria,
       t.codigo      AS talla,
       co.nombre     AS color,
       p.estado      AS estado_producto,
       c.estado      AS estado_categoria
FROM productos p
JOIN categorias_producto c ON c.id  = p.categoria_id
JOIN tallas              t ON t.id  = p.talla_id
JOIN colores            co ON co.id = p.color_id;

COMMENT ON VIEW vw_productos_categorias IS 'Ejercicio 4.1: productos con su categoría, talla y color.';

-- Prueba
SELECT * FROM vw_productos_categorias ORDER BY categoria, codigo;
