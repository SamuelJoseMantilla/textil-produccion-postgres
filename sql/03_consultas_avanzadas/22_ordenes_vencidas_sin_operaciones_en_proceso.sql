-- =====================================================================
--  3.22  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Identifique las órdenes planificadas o en proceso cuya fecha prevista
--              haya pasado y que no tengan operaciones en proceso.
-- Explicación: «Haya pasado» se interpreta como fecha_prevista < fecha de corte (por
--              defecto CURRENT_DATE; para una prueba reproducible fije una fecha en el
--              CTE). NOT EXISTS descarta las órdenes con alguna operación en_proceso.
-- Prueba:      Con los datos de prueba → Depende de la fecha actual. Al 2026-12-14:
--              OP-2026-003 y OP-2026-010.
-- ---------------------------------------------------------------------
WITH parametros AS (
    SELECT CURRENT_DATE AS fecha_corte      -- p. ej. DATE '2026-12-14' para una prueba fija
)
SELECT o.codigo AS orden, o.estado, o.fecha_prevista,
       pa.fecha_corte - o.fecha_prevista AS dias_de_retraso
FROM ordenes_produccion o
CROSS JOIN parametros pa
WHERE o.estado IN ('planificada', 'en_proceso')
  AND o.fecha_prevista < pa.fecha_corte
  AND NOT EXISTS (
        SELECT 1 FROM operaciones op
        WHERE op.orden_id = o.id AND op.estado = 'en_proceso'
  )
ORDER BY dias_de_retraso DESC, o.codigo;
