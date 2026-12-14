-- =====================================================================
--  2.14  Consultas SQL intermedias
-- =====================================================================
-- Enunciado:   Consulte los materiales cuya existencia actual sea menor o igual a su
--              existencia mínima, indicando su unidad de medida.
-- Explicación: Comparación directa entre dos columnas de la misma fila; se muestra el
--              faltante para llegar al mínimo.
-- Prueba:      Con los datos de prueba → 6 materiales: MAT-002, MAT-004, MAT-009,
--              MAT-010, MAT-011, MAT-012.
-- ---------------------------------------------------------------------
SELECT m.codigo,
       m.nombre                                 AS material,
       m.existencia_actual,
       m.existencia_minima,
       um.simbolo                               AS unidad,
       m.existencia_minima - m.existencia_actual AS faltante_para_minimo,
       m.estado
FROM materiales m
JOIN unidades_medida um ON um.id = m.unidad_medida_id
WHERE m.existencia_actual <= m.existencia_minima
ORDER BY m.codigo;
