-- =====================================================================
--  2.19  Consultas SQL intermedias
-- =====================================================================
-- Enunciado:   Cuente las operaciones por tipo y estado para cada área.
-- Explicación: Agrupación por tres columnas. Solo aparecen combinaciones que existen
--              (INNER JOIN).
-- Prueba:      Con los datos de prueba → 11 combinaciones; Línea modular tiene una
--              completada de cada tipo.
-- ---------------------------------------------------------------------
SELECT a.nombre     AS area,
       t.nombre     AS tipo_operacion,
       op.estado,
       COUNT(*)     AS cantidad
FROM operaciones op
JOIN areas           a ON a.id = op.area_id
JOIN tipos_operacion t ON t.id = op.tipo_operacion_id
GROUP BY a.nombre, t.nombre, t.orden_presentacion, op.estado
ORDER BY a.nombre, t.orden_presentacion, op.estado;
