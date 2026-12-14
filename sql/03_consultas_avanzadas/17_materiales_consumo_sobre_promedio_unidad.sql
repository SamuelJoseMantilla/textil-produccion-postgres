-- =====================================================================
--  3.17  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Determine los materiales cuyo consumo en un período supere el promedio
--              de consumo por material de la misma unidad de medida, incluidos los
--              materiales sin consumo en el promedio.
-- Explicación: No se mezclan unidades (regla 12): el promedio se calcula con AVG() OVER
--              (PARTITION BY unidad). Los materiales sin consumo en el período entran
--              al promedio con 0 gracias al LEFT JOIN + COALESCE.
-- Prueba:      Con los datos de prueba → Sep–nov 2026: MAT-004 (cono), MAT-001 y
--              MAT-003 (m), MAT-008, MAT-006 y MAT-009 (und).
-- ---------------------------------------------------------------------
WITH parametros AS (
    SELECT DATE '2026-09-01' AS desde,
           DATE '2026-11-30' AS hasta
),
consumo AS (
    SELECT m.id, m.codigo, m.nombre, m.unidad_medida_id,
           COALESCE(SUM(c.cantidad), 0) AS consumo_periodo
    FROM materiales m
    CROSS JOIN parametros pa
    LEFT JOIN consumos_material c
           ON c.material_id = m.id
          AND c.fecha_consumo >= pa.desde
          AND c.fecha_consumo <  pa.hasta + 1
    GROUP BY m.id, m.codigo, m.nombre, m.unidad_medida_id
),
con_promedio AS (
    SELECT c.*, AVG(c.consumo_periodo) OVER (PARTITION BY c.unidad_medida_id) AS promedio_unidad
    FROM consumo c
)
SELECT cp.codigo, cp.nombre AS material, um.simbolo AS unidad,
       cp.consumo_periodo,
       ROUND(cp.promedio_unidad, 3) AS promedio_misma_unidad
FROM con_promedio cp
JOIN unidades_medida um ON um.id = cp.unidad_medida_id
WHERE cp.consumo_periodo > cp.promedio_unidad
ORDER BY um.simbolo, cp.consumo_periodo DESC;
