-- =====================================================================
--  3.14  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Muestre la tasa de aprobación de cada orden y su diferencia en puntos
--              porcentuales frente al promedio simple de las órdenes con inspecciones.
-- Explicación: AVG() ignora NULL, así que el promedio sobre todas las órdenes ya es el
--              de las órdenes con inspecciones. La diferencia queda NULL para órdenes
--              sin inspecciones.
-- Prueba:      Con los datos de prueba → Promedio 91.08 %; OP-2026-002 queda a -11.08
--              pp.
-- ---------------------------------------------------------------------
WITH tasas AS (
    SELECT o.codigo,
           SUM(i.unidades_aprobadas) * 100.0 / NULLIF(SUM(i.unidades_inspeccionadas), 0) AS tasa_aprobacion
    FROM ordenes_produccion o
    LEFT JOIN inspecciones_calidad i ON i.orden_id = o.id
    GROUP BY o.id, o.codigo
),
con_promedio AS (
    SELECT t.*, AVG(t.tasa_aprobacion) OVER () AS promedio_simple
    FROM tasas t
)
SELECT codigo AS orden,
       ROUND(tasa_aprobacion, 2)                   AS tasa_aprobacion_pct,
       ROUND(promedio_simple, 2)                   AS promedio_simple_pct,
       ROUND(tasa_aprobacion - promedio_simple, 2) AS diferencia_pp
FROM con_promedio
ORDER BY codigo;
