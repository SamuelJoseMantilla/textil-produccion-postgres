-- =====================================================================
--  3.2  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Consulte los productos cuya cantidad de órdenes en proceso sea superior
--              al promedio por producto, incluyendo en el promedio los productos sin
--              órdenes en proceso.
-- Explicación: El conteo se hace con LEFT JOIN desde productos, así los productos sin
--              órdenes en proceso valen 0 y entran en el promedio. AVG() OVER ()
--              calcula el promedio sobre todas las filas sin perder el detalle.
-- Prueba:      Con los datos de prueba → Promedio 0.57 (4 / 7 productos): PRD-001,
--              PRD-003, PRD-005 y PRD-006.
-- ---------------------------------------------------------------------
WITH conteo AS (
    SELECT p.id, p.codigo, p.nombre,
           COUNT(o.id) AS ordenes_en_proceso
    FROM productos p
    LEFT JOIN ordenes_produccion o
           ON o.producto_id = p.id
          AND o.estado      = 'en_proceso'
    GROUP BY p.id, p.codigo, p.nombre
),
con_promedio AS (
    SELECT c.*, AVG(c.ordenes_en_proceso) OVER () AS promedio_por_producto
    FROM conteo c
)
SELECT codigo, nombre AS producto, ordenes_en_proceso,
       ROUND(promedio_por_producto, 2) AS promedio_por_producto
FROM con_promedio
WHERE ordenes_en_proceso > promedio_por_producto
ORDER BY ordenes_en_proceso DESC, codigo;
