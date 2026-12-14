-- =====================================================================
--  2.7  Consultas SQL intermedias
-- =====================================================================
-- Enunciado:   Cuente las órdenes por estado para cada producto, incluidos los
--              productos sin órdenes.
-- Explicación: CROSS JOIN entre productos y el catálogo estados_orden para obtener
--              todas las combinaciones, y LEFT JOIN a las órdenes con ambas condiciones
--              en el ON. Así un producto sin órdenes aparece con 0 en cada estado.
-- Prueba:      Con los datos de prueba → 28 filas (7 productos × 4 estados); PRD-007
--              tiene 0 en todos.
-- ---------------------------------------------------------------------
SELECT p.codigo,
       p.nombre      AS producto,
       e.codigo      AS estado,
       COUNT(o.id)   AS cantidad_ordenes
FROM productos p
CROSS JOIN estados_orden e
LEFT JOIN ordenes_produccion o
       ON o.producto_id = p.id
      AND o.estado      = e.codigo
GROUP BY p.id, p.codigo, p.nombre, e.codigo
ORDER BY p.codigo, e.codigo;
