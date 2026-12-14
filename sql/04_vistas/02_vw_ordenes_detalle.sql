-- =====================================================================
--  4.2  Vistas y vistas materializadas
-- =====================================================================
-- Enunciado:   Cree una vista que muestre las órdenes junto con el producto, cantidad
--              planificada, estado y fecha prevista.
-- Explicación: Vista sobre ordenes_produccion y productos para reportes de seguimiento.
-- Prueba:      Con los datos de prueba → 10 órdenes.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_ordenes_detalle AS
SELECT o.id                   AS orden_id,
       o.codigo               AS orden,
       p.id                   AS producto_id,
       p.codigo               AS codigo_producto,
       p.nombre               AS producto,
       o.cantidad_planificada,
       o.estado,
       o.fecha_creacion,
       o.fecha_prevista,
       o.fecha_real_finalizacion
FROM ordenes_produccion o
JOIN productos p ON p.id = o.producto_id;

COMMENT ON VIEW vw_ordenes_detalle IS 'Ejercicio 4.2: órdenes con producto, cantidad, estado y fecha prevista.';

-- Prueba
SELECT orden, producto, cantidad_planificada, estado, fecha_prevista
FROM vw_ordenes_detalle
ORDER BY orden;
