-- =====================================================================
--  2.12  Consultas SQL intermedias
-- =====================================================================
-- Enunciado:   Identifique los productos para los cuales no existan órdenes de
--              producción.
-- Explicación: Antijoin con NOT EXISTS sobre ordenes_produccion.
-- Prueba:      Con los datos de prueba → PRD-007 Uniforme industrial.
-- ---------------------------------------------------------------------
SELECT p.codigo, p.nombre AS producto, p.estado
FROM productos p
WHERE NOT EXISTS (
    SELECT 1 FROM ordenes_produccion o WHERE o.producto_id = p.id
)
ORDER BY p.codigo;
