-- =====================================================================
--  4.5  Vistas y vistas materializadas
-- =====================================================================
-- Enunciado:   Cree una vista con los totales inspeccionados, aprobados y rechazados, y
--              las tasas de calidad por orden, incluidas las órdenes sin inspecciones.
-- Explicación: Agregado previo de inspecciones + LEFT JOIN. Totales en 0 y tasas NULL
--              para órdenes sin inspecciones (regla 10). Incluye el avance de
--              inspección.
-- Prueba:      Con los datos de prueba → Mismos valores que 3.08 y 3.10 en una sola
--              vista.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_calidad_por_orden AS
SELECT o.id     AS orden_id,
       o.codigo AS orden,
       o.estado,
       o.cantidad_planificada,
       COALESCE(i.inspeccionadas, 0) AS unidades_inspeccionadas,
       COALESCE(i.aprobadas, 0)      AS unidades_aprobadas,
       COALESCE(i.rechazadas, 0)     AS unidades_rechazadas,
       ROUND(COALESCE(i.inspeccionadas, 0) * 100.0 / o.cantidad_planificada, 2) AS avance_inspeccion_pct,
       ROUND(i.aprobadas  * 100.0 / NULLIF(i.inspeccionadas, 0), 2)            AS tasa_aprobacion_pct,
       ROUND(i.rechazadas * 100.0 / NULLIF(i.inspeccionadas, 0), 2)            AS tasa_rechazo_pct
FROM ordenes_produccion o
LEFT JOIN (SELECT orden_id,
                  SUM(unidades_inspeccionadas) AS inspeccionadas,
                  SUM(unidades_aprobadas)      AS aprobadas,
                  SUM(unidades_rechazadas)     AS rechazadas
           FROM inspecciones_calidad
           GROUP BY orden_id) i ON i.orden_id = o.id;

COMMENT ON VIEW vw_calidad_por_orden IS 'Ejercicio 4.5: totales y tasas de calidad por orden.';

-- Prueba
SELECT * FROM vw_calidad_por_orden ORDER BY orden;
