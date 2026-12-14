-- =====================================================================
--  3.19  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Utilice CTE independientes para consolidar por orden las operaciones
--              completadas, los materiales distintos consumidos y las unidades
--              inspeccionadas, sin multiplicar registros.
-- Explicación: Cada CTE agrega una sola tabla hija y devuelve como máximo una fila por
--              orden. Al unirlas con LEFT JOIN a ordenes_produccion la relación es 1:1
--              y las sumas no se multiplican. Uniendo las tres tablas hijas de una vez,
--              cada inspección se repetiría por cada operación y cada consumo.
-- Prueba:      Con los datos de prueba → OP-2026-002: 4 operaciones, 6 materiales, 50
--              unidades; OP-2026-008: 0, 1, 0.
-- ---------------------------------------------------------------------
WITH ops AS (
    SELECT orden_id, COUNT(*) AS operaciones_completadas
    FROM operaciones
    WHERE estado = 'completada'
    GROUP BY orden_id
),
mats AS (
    SELECT orden_id, COUNT(DISTINCT material_id) AS materiales_distintos
    FROM consumos_material
    GROUP BY orden_id
),
insp AS (
    SELECT orden_id, SUM(unidades_inspeccionadas) AS unidades_inspeccionadas
    FROM inspecciones_calidad
    GROUP BY orden_id
)
SELECT o.codigo AS orden,
       o.estado,
       COALESCE(ops.operaciones_completadas, 0)  AS operaciones_completadas,
       COALESCE(mats.materiales_distintos, 0)    AS materiales_distintos,
       COALESCE(insp.unidades_inspeccionadas, 0) AS unidades_inspeccionadas
FROM ordenes_produccion o
LEFT JOIN ops  ON ops.orden_id  = o.id
LEFT JOIN mats ON mats.orden_id = o.id
LEFT JOIN insp ON insp.orden_id = o.id
ORDER BY o.codigo;
