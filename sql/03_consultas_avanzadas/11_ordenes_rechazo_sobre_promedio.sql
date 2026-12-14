-- =====================================================================
--  3.11  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Identifique las órdenes cuya tasa de rechazo sea superior al promedio
--              simple de las tasas de las órdenes con inspecciones.
-- Explicación: Promedio simple = promedio de las tasas de cada orden (no la tasa global
--              de todas las unidades). Solo se consideran órdenes con inspecciones
--              (INNER JOIN con el agregado).
-- Prueba:      Con los datos de prueba → Promedio simple 8.92 %: solo OP-2026-002 (20
--              %).
-- ---------------------------------------------------------------------
WITH tasas AS (
    SELECT o.id, o.codigo,
           SUM(i.unidades_rechazadas) * 100.0 / SUM(i.unidades_inspeccionadas) AS tasa_rechazo
    FROM ordenes_produccion o
    JOIN inspecciones_calidad i ON i.orden_id = o.id
    GROUP BY o.id, o.codigo
),
con_promedio AS (
    SELECT t.*, AVG(t.tasa_rechazo) OVER () AS promedio_simple
    FROM tasas t
)
SELECT codigo AS orden,
       ROUND(tasa_rechazo, 2)    AS tasa_rechazo_pct,
       ROUND(promedio_simple, 2) AS promedio_simple_pct
FROM con_promedio
WHERE tasa_rechazo > promedio_simple
ORDER BY tasa_rechazo DESC, codigo;
