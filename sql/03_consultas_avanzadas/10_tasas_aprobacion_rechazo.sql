-- =====================================================================
--  3.10  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Calcule por orden las tasas de aprobación y rechazo, incluyendo órdenes
--              sin inspecciones.
-- Explicación: Se agregan las inspecciones por orden y se divide con
--              NULLIF(inspeccionadas, 0): sin inspecciones el divisor es NULL y la tasa
--              queda NULL («sin información», regla 10).
-- Prueba:      Con los datos de prueba → OP-2026-002: 80 % / 20 %; órdenes sin
--              inspecciones con tasas NULL.
-- ---------------------------------------------------------------------
SELECT o.codigo AS orden,
       o.estado,
       COALESCE(i.inspeccionadas, 0) AS inspeccionadas,
       COALESCE(i.aprobadas, 0)      AS aprobadas,
       COALESCE(i.rechazadas, 0)     AS rechazadas,
       ROUND(i.aprobadas  * 100.0 / NULLIF(i.inspeccionadas, 0), 2) AS tasa_aprobacion_pct,
       ROUND(i.rechazadas * 100.0 / NULLIF(i.inspeccionadas, 0), 2) AS tasa_rechazo_pct
FROM ordenes_produccion o
LEFT JOIN (SELECT orden_id,
                  SUM(unidades_inspeccionadas) AS inspeccionadas,
                  SUM(unidades_aprobadas)      AS aprobadas,
                  SUM(unidades_rechazadas)     AS rechazadas
           FROM inspecciones_calidad GROUP BY orden_id) i ON i.orden_id = o.id
ORDER BY o.codigo;
