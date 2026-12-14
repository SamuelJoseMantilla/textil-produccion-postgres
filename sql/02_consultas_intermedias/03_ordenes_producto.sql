-- =====================================================================
--  2.3  Consultas SQL intermedias
-- =====================================================================
-- Enunciado:   Liste las órdenes de producción con el código y nombre del producto.
-- Explicación: INNER JOIN ordenes_produccion → productos.
-- Prueba:      Con los datos de prueba → 10 órdenes (OP-2026-001 a OP-2026-010) con su
--              producto.
-- ---------------------------------------------------------------------
SELECT op.codigo        AS orden,
       p.codigo         AS codigo_producto,
       p.nombre         AS producto,
       op.cantidad_planificada,
       op.estado,
       op.fecha_creacion::date AS fecha_creacion
FROM ordenes_produccion op
JOIN productos p ON p.id = op.producto_id
ORDER BY op.codigo;
