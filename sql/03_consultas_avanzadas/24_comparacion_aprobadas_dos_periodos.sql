-- =====================================================================
--  3.24  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Compare las unidades aprobadas de cada producto entre dos períodos de
--              inspección indicados; muestre la diferencia absoluta y la variación
--              porcentual si el primer valor es mayor que cero.
-- Explicación: Las dos sumas se obtienen en una sola pasada con SUM(...) FILTER por
--              período. Se incluyen todos los productos (0 si no tuvieron
--              inspecciones). La variación es NULL cuando el primer período es 0, para
--              no dividir por cero.
-- Prueba:      Con los datos de prueba → Sep–oct vs nov–dic: PRD-001 96 → 110 (+14.58
--              %), PRD-004 40 → 0 (-100 %), PRD-003 0 → 29 (sin variación).
-- ---------------------------------------------------------------------
WITH parametros AS (
    SELECT DATE '2026-09-01' AS p1_desde, DATE '2026-10-31' AS p1_hasta,
           DATE '2026-11-01' AS p2_desde, DATE '2026-12-31' AS p2_hasta
),
aprobadas AS (
    SELECT p.id, p.codigo, p.nombre,
           COALESCE(SUM(i.unidades_aprobadas) FILTER (
               WHERE i.fecha_inspeccion >= pa.p1_desde AND i.fecha_inspeccion < pa.p1_hasta + 1), 0) AS periodo_1,
           COALESCE(SUM(i.unidades_aprobadas) FILTER (
               WHERE i.fecha_inspeccion >= pa.p2_desde AND i.fecha_inspeccion < pa.p2_hasta + 1), 0) AS periodo_2
    FROM productos p
    CROSS JOIN parametros pa
    LEFT JOIN ordenes_produccion   o ON o.producto_id = p.id
    LEFT JOIN inspecciones_calidad i ON i.orden_id    = o.id
    GROUP BY p.id, p.codigo, p.nombre
)
SELECT codigo, nombre AS producto,
       periodo_1, periodo_2,
       periodo_2 - periodo_1 AS diferencia_absoluta,
       CASE WHEN periodo_1 > 0
            THEN ROUND((periodo_2 - periodo_1) * 100.0 / periodo_1, 2)
       END AS variacion_pct
FROM aprobadas
ORDER BY codigo;
