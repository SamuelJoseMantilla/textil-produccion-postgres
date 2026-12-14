-- =====================================================================
--  2.13  Consultas SQL intermedias
-- =====================================================================
-- Enunciado:   Determine cuántas operaciones completadas tiene cada operario, incluidos
--              quienes no tengan operaciones completadas.
-- Explicación: LEFT JOIN con el filtro de estado dentro del ON y COUNT(op.id) para
--              obtener 0 en quienes no tienen.
-- Prueba:      Con los datos de prueba → Kevin Suárez 4; ... Paola, Sandra y Óscar con
--              0.
-- ---------------------------------------------------------------------
SELECT o.documento,
       o.nombres || ' ' || o.apellidos AS operario,
       a.nombre                        AS area,
       COUNT(op.id)                    AS operaciones_completadas
FROM operarios o
JOIN areas a ON a.id = o.area_id
LEFT JOIN operaciones op
       ON op.operario_id = o.id
      AND op.estado      = 'completada'
GROUP BY o.id, o.documento, o.nombres, o.apellidos, a.nombre
ORDER BY operaciones_completadas DESC, operario;
