-- =====================================================================
--  2.17  Consultas SQL intermedias
-- =====================================================================
-- Enunciado:   Muestre para cada orden la cantidad de operaciones pendientes, en
--              proceso, completadas y canceladas en columnas separadas.
-- Explicación: Pivote con COUNT(*) FILTER (WHERE ...), sintaxis de PostgreSQL
--              equivalente a SUM(CASE WHEN ... THEN 1 ELSE 0 END). LEFT JOIN para
--              incluir órdenes sin operaciones (todo 0).
-- Prueba:      Con los datos de prueba → OP-2026-004: 0 pendientes, 2 en proceso, 1
--              completada; OP-2026-005 todo en 0.
-- ---------------------------------------------------------------------
SELECT o.codigo AS orden,
       o.estado AS estado_orden,
       COUNT(op.id) FILTER (WHERE op.estado = 'pendiente')  AS pendientes,
       COUNT(op.id) FILTER (WHERE op.estado = 'en_proceso') AS en_proceso,
       COUNT(op.id) FILTER (WHERE op.estado = 'completada') AS completadas,
       COUNT(op.id) FILTER (WHERE op.estado = 'cancelada')  AS canceladas,
       COUNT(op.id)                                         AS total
FROM ordenes_produccion o
LEFT JOIN operaciones op ON op.orden_id = o.id
GROUP BY o.id, o.codigo, o.estado
ORDER BY o.codigo;
