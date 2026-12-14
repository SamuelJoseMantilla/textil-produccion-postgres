-- =====================================================================
--  2.8  Consultas SQL intermedias
-- =====================================================================
-- Enunciado:   Determine cuántas operaciones en proceso existen por área, incluidas las
--              áreas sin operaciones en proceso.
-- Explicación: El filtro estado = 'en_proceso' va en el ON del LEFT JOIN, no en WHERE;
--              en WHERE eliminaría las áreas sin coincidencias.
-- Prueba:      Con los datos de prueba → Confección 2; las otras 6 áreas en 0 (incluida
--              Diseño).
-- ---------------------------------------------------------------------
SELECT a.nombre     AS area,
       COUNT(op.id) AS operaciones_en_proceso
FROM areas a
LEFT JOIN operaciones op
       ON op.area_id = a.id
      AND op.estado  = 'en_proceso'
GROUP BY a.id, a.nombre
ORDER BY operaciones_en_proceso DESC, a.nombre;
