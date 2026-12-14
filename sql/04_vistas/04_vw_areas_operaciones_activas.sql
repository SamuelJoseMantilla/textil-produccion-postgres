-- =====================================================================
--  4.4  Vistas y vistas materializadas
-- =====================================================================
-- Enunciado:   Cree una vista que muestre por área la cantidad de operaciones
--              pendientes y en proceso, incluidas las áreas sin operaciones.
-- Explicación: LEFT JOIN desde areas y conteos con FILTER; las áreas sin operaciones
--              salen con 0.
-- Prueba:      Con los datos de prueba → Acabado 1 pendiente, Confección 2 en proceso,
--              el resto en 0.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_areas_operaciones_activas AS
SELECT a.id     AS area_id,
       a.nombre AS area,
       COUNT(op.id) FILTER (WHERE op.estado = 'pendiente')  AS pendientes,
       COUNT(op.id) FILTER (WHERE op.estado = 'en_proceso') AS en_proceso
FROM areas a
LEFT JOIN operaciones op ON op.area_id = a.id
GROUP BY a.id, a.nombre;

COMMENT ON VIEW vw_areas_operaciones_activas IS 'Ejercicio 4.4: operaciones pendientes y en proceso por área.';

-- Prueba
SELECT * FROM vw_areas_operaciones_activas ORDER BY area;
