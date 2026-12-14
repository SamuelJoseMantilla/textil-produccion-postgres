-- =====================================================================
--  4.6  Vistas y vistas materializadas
-- =====================================================================
-- Enunciado:   Cree una vista materializada con unidades inspeccionadas, aprobadas y
--              rechazadas por producto y mes de inspección.
-- Explicación: A diferencia de una vista normal, la vista materializada guarda el
--              resultado en disco: es rápida de consultar, pero no ve inspecciones
--              nuevas hasta que se ejecute REFRESH MATERIALIZED VIEW (ver 4.7). Se
--              borra y se crea de nuevo para que el archivo se pueda ejecutar varias
--              veces.
-- Prueba:      Con los datos de prueba → 5 filas (producto × mes).
-- ---------------------------------------------------------------------
DROP MATERIALIZED VIEW IF EXISTS mv_calidad_producto_mes;

CREATE MATERIALIZED VIEW mv_calidad_producto_mes AS
SELECT o.producto_id,
       p.codigo                                       AS codigo_producto,
       p.nombre                                       AS producto,
       date_trunc('month', i.fecha_inspeccion)::date  AS mes,
       SUM(i.unidades_inspeccionadas)                 AS unidades_inspeccionadas,
       SUM(i.unidades_aprobadas)                      AS unidades_aprobadas,
       SUM(i.unidades_rechazadas)                     AS unidades_rechazadas
FROM inspecciones_calidad i
JOIN ordenes_produccion o ON o.id = i.orden_id
JOIN productos          p ON p.id = o.producto_id
GROUP BY o.producto_id, p.codigo, p.nombre, date_trunc('month', i.fecha_inspeccion)
WITH DATA;

COMMENT ON MATERIALIZED VIEW mv_calidad_producto_mes IS 'Ejercicio 4.6: calidad por producto y mes de inspección.';

-- Prueba
SELECT * FROM mv_calidad_producto_mes ORDER BY codigo_producto, mes;
