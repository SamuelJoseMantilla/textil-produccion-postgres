-- =====================================================================
--  4.3  Vistas y vistas materializadas
-- =====================================================================
-- Enunciado:   Cree una vista que presente por material la existencia actual,
--              existencia mínima, unidad y un indicador de existencia baja.
-- Explicación: El indicador es una expresión booleana (existencia_actual <=
--              existencia_minima), con el mismo criterio de 2.14. Al calcularse en la
--              vista nunca queda desactualizado.
-- Prueba:      Con los datos de prueba → existencia_baja = true en 6 materiales (los
--              mismos de 2.14).
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_materiales_existencia AS
SELECT m.id        AS material_id,
       m.codigo,
       m.nombre    AS material,
       m.existencia_actual,
       m.existencia_minima,
       um.nombre   AS unidad,
       um.simbolo,
       m.existencia_actual <= m.existencia_minima AS existencia_baja,
       m.estado
FROM materiales m
JOIN unidades_medida um ON um.id = m.unidad_medida_id;

COMMENT ON VIEW vw_materiales_existencia IS 'Ejercicio 4.3: existencias por material con indicador de existencia baja.';

-- Prueba: todos los materiales y luego solo los de existencia baja
SELECT * FROM vw_materiales_existencia ORDER BY codigo;
SELECT codigo, material, existencia_actual, existencia_minima, simbolo
FROM vw_materiales_existencia
WHERE existencia_baja
ORDER BY codigo;
