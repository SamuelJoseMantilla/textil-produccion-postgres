-- =====================================================================
--  2.9  Consultas SQL intermedias
-- =====================================================================
-- Enunciado:   Muestre los materiales junto con sus proveedores asociados y unidad de
--              medida.
-- Explicación: Se recorre la tabla puente proveedor_material (relación N:M). Solo
--              aparecen materiales con al menos un proveedor; los que no tienen se
--              consultan en el ejercicio 2.11.
-- Prueba:      Con los datos de prueba → 15 asociaciones; MAT-011 no aparece porque no
--              tiene proveedor.
-- ---------------------------------------------------------------------
SELECT m.codigo,
       m.nombre        AS material,
       um.nombre       AS unidad,
       um.simbolo,
       pr.razon_social AS proveedor,
       pr.estado       AS estado_proveedor
FROM materiales m
JOIN unidades_medida    um ON um.id = m.unidad_medida_id
JOIN proveedor_material pm ON pm.material_id = m.id
JOIN proveedores        pr ON pr.id = pm.proveedor_id
ORDER BY m.codigo, pr.razon_social;
