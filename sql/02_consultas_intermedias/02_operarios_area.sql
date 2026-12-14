-- =====================================================================
--  2.2  Consultas SQL intermedias
-- =====================================================================
-- Enunciado:   Muestre los operarios junto con el nombre del área a la que pertenecen.
-- Explicación: INNER JOIN operarios → areas. Se concatena el nombre completo.
-- Prueba:      Con los datos de prueba → 10 operarios; Paola Díaz aparece como inactiva
--              en Confección.
-- ---------------------------------------------------------------------
SELECT o.documento,
       o.nombres || ' ' || o.apellidos AS operario,
       a.nombre                        AS area,
       o.estado
FROM operarios o
JOIN areas a ON a.id = o.area_id
ORDER BY a.nombre, o.apellidos, o.nombres;
