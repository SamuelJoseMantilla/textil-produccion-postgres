-- =====================================================================
--  3.4  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Identifique los productos que tengan al menos una orden finalizada y
--              otra cancelada.
-- Explicación: Se agrupa por producto y se exige en HAVING que existan ambos estados,
--              contando cada uno con FILTER.
-- Prueba:      Con los datos de prueba → PRD-004 Pantalón dril clásico.
-- ---------------------------------------------------------------------
SELECT p.codigo, p.nombre AS producto,
       COUNT(*) FILTER (WHERE o.estado = 'finalizada') AS finalizadas,
       COUNT(*) FILTER (WHERE o.estado = 'cancelada')  AS canceladas
FROM productos p
JOIN ordenes_produccion o ON o.producto_id = p.id
GROUP BY p.id, p.codigo, p.nombre
HAVING COUNT(*) FILTER (WHERE o.estado = 'finalizada') > 0
   AND COUNT(*) FILTER (WHERE o.estado = 'cancelada')  > 0
ORDER BY p.codigo;
