-- =====================================================================
--  3.7  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Muestre por producto columnas separadas con las cantidades de órdenes
--              planificadas, en proceso, finalizadas y canceladas.
-- Explicación: Pivote con COUNT(...) FILTER y LEFT JOIN para incluir productos sin
--              órdenes.
-- Prueba:      Con los datos de prueba → PRD-004: 0, 0, 1, 1; PRD-007 todo en 0.
-- ---------------------------------------------------------------------
SELECT p.codigo,
       p.nombre AS producto,
       COUNT(o.id) FILTER (WHERE o.estado = 'planificada') AS planificadas,
       COUNT(o.id) FILTER (WHERE o.estado = 'en_proceso')  AS en_proceso,
       COUNT(o.id) FILTER (WHERE o.estado = 'finalizada')  AS finalizadas,
       COUNT(o.id) FILTER (WHERE o.estado = 'cancelada')   AS canceladas,
       COUNT(o.id)                                         AS total
FROM productos p
LEFT JOIN ordenes_produccion o ON o.producto_id = p.id
GROUP BY p.id, p.codigo, p.nombre
ORDER BY p.codigo;
