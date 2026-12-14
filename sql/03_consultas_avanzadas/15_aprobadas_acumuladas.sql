-- =====================================================================
--  3.15  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Calcule por orden la cantidad acumulada de unidades aprobadas según la
--              fecha de inspección, agrupando primero las inspecciones de una misma
--              fecha.
-- Explicación: Primero se suman las inspecciones de una misma fecha (GROUP BY orden,
--              fecha) y luego SUM() OVER con PARTITION BY orden ORDER BY fecha acumula.
--              Si no se agrupara antes, dos inspecciones del mismo día darían dos filas
--              con el mismo acumulado.
-- Prueba:      Con los datos de prueba → OP-2026-009: 2026-11-27 → 55; 2026-12-02 (dos
--              inspecciones agrupadas) → 110.
-- ---------------------------------------------------------------------
WITH por_fecha AS (
    SELECT i.orden_id,
           i.fecha_inspeccion::date  AS fecha,
           SUM(i.unidades_aprobadas) AS aprobadas_del_dia
    FROM inspecciones_calidad i
    GROUP BY i.orden_id, i.fecha_inspeccion::date
)
SELECT o.codigo AS orden,
       pf.fecha,
       pf.aprobadas_del_dia,
       SUM(pf.aprobadas_del_dia) OVER (PARTITION BY pf.orden_id ORDER BY pf.fecha) AS aprobadas_acumuladas
FROM por_fecha pf
JOIN ordenes_produccion o ON o.id = pf.orden_id
ORDER BY o.codigo, pf.fecha;
