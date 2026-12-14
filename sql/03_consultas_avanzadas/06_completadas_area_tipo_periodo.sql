-- =====================================================================
--  3.6  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Calcule por área y tipo de operación la cantidad de operaciones
--              completadas durante un período de finalización indicado.
-- Explicación: Filtro por fecha_finalizacion con límites incluidos; agrupación por área
--              y tipo.
-- Prueba:      Con los datos de prueba → Sep–nov 2026: Corte/Corte 4,
--              Confección/Confección 3, y 1 por tipo en Línea modular.
-- ---------------------------------------------------------------------
WITH parametros AS (
    SELECT DATE '2026-09-01' AS desde,
           DATE '2026-11-30' AS hasta
)
SELECT a.nombre AS area,
       t.nombre AS tipo_operacion,
       COUNT(*) AS operaciones_completadas
FROM operaciones op
JOIN areas           a ON a.id = op.area_id
JOIN tipos_operacion t ON t.id = op.tipo_operacion_id
CROSS JOIN parametros pa
WHERE op.estado = 'completada'
  AND op.fecha_finalizacion >= pa.desde
  AND op.fecha_finalizacion <  pa.hasta + 1
GROUP BY a.nombre, t.nombre, t.orden_presentacion
ORDER BY a.nombre, t.orden_presentacion;
