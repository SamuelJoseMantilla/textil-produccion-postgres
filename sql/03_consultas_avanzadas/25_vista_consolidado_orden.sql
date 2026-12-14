-- =====================================================================
--  3.25  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Construya una vista que consolide por orden las operaciones completadas,
--              los materiales distintos consumidos y las unidades inspeccionadas,
--              evitando duplicidades.
-- Explicación: Misma técnica que 3.19 (subconsultas agregadas por separado, una fila
--              por orden) encapsulada en una vista reutilizable. CREATE OR REPLACE
--              permite ejecutar el archivo varias veces.
-- Prueba:      Con los datos de prueba → Crea vw_consolidado_orden; mismo resultado que
--              3.19.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_consolidado_orden AS
SELECT o.id     AS orden_id,
       o.codigo AS orden,
       o.estado,
       o.cantidad_planificada,
       COALESCE(ops.operaciones_completadas, 0)  AS operaciones_completadas,
       COALESCE(mats.materiales_distintos, 0)    AS materiales_distintos,
       COALESCE(insp.unidades_inspeccionadas, 0) AS unidades_inspeccionadas
FROM ordenes_produccion o
LEFT JOIN (SELECT orden_id, COUNT(*) AS operaciones_completadas
           FROM operaciones WHERE estado = 'completada'
           GROUP BY orden_id) ops ON ops.orden_id = o.id
LEFT JOIN (SELECT orden_id, COUNT(DISTINCT material_id) AS materiales_distintos
           FROM consumos_material
           GROUP BY orden_id) mats ON mats.orden_id = o.id
LEFT JOIN (SELECT orden_id, SUM(unidades_inspeccionadas) AS unidades_inspeccionadas
           FROM inspecciones_calidad
           GROUP BY orden_id) insp ON insp.orden_id = o.id;

COMMENT ON VIEW vw_consolidado_orden IS 'Ejercicio 3.25: consolidado por orden sin multiplicar registros.';

-- Prueba
SELECT * FROM vw_consolidado_orden ORDER BY orden;
