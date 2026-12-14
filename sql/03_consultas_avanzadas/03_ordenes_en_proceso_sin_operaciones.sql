-- =====================================================================
--  3.3  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Identifique las órdenes en proceso que aún no tengan operaciones
--              registradas.
-- Explicación: Antijoin con NOT EXISTS.
-- Prueba:      Con los datos de prueba → OP-2026-005.
-- ---------------------------------------------------------------------
SELECT o.codigo AS orden, p.nombre AS producto, o.cantidad_planificada,
       o.fecha_creacion::date AS fecha_creacion, o.fecha_prevista
FROM ordenes_produccion o
JOIN productos p ON p.id = o.producto_id
WHERE o.estado = 'en_proceso'
  AND NOT EXISTS (SELECT 1 FROM operaciones op WHERE op.orden_id = o.id)
ORDER BY o.codigo;
