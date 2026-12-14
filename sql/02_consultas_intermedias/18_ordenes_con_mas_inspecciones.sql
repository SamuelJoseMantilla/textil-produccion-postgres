-- =====================================================================
--  2.18  Consultas SQL intermedias
-- =====================================================================
-- Enunciado:   Identifique las órdenes con más de una cantidad indicada de
--              inspecciones.
-- Explicación: Parámetro en el CTE parametros; agrupación por orden y HAVING sobre el
--              conteo.
-- Prueba:      Con los datos de prueba → Con cantidad_minima = 1: OP-2026-009 (3),
--              OP-2026-001 (2), OP-2026-002 (2).
-- ---------------------------------------------------------------------
WITH parametros AS (
    SELECT 1 AS cantidad_minima          -- «más de» esta cantidad de inspecciones
)
SELECT o.codigo    AS orden,
       COUNT(i.id) AS cantidad_inspecciones,
       SUM(i.unidades_inspeccionadas) AS unidades_inspeccionadas
FROM ordenes_produccion o
JOIN inspecciones_calidad i ON i.orden_id = o.id
GROUP BY o.id, o.codigo
HAVING COUNT(i.id) > (SELECT cantidad_minima FROM parametros)
ORDER BY cantidad_inspecciones DESC, o.codigo;
