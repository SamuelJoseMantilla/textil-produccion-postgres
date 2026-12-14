-- =====================================================================
--  2.20  Consultas SQL intermedias
-- =====================================================================
-- Enunciado:   Calcule por producto la cantidad de órdenes distintas y de inspecciones
--              distintas, evitando duplicaciones por las relaciones.
-- Explicación: Al unir producto → órdenes → inspecciones, cada orden se repite una vez
--              por inspección. COUNT(DISTINCT ...) cuenta cada identificador una sola
--              vez. Las unidades no se suman aquí, porque SUM sí se multiplicaría (para
--              eso, ver 3.19).
-- Prueba:      Con los datos de prueba → PRD-001: 2 órdenes y 5 inspecciones; PRD-007:
--              0 y 0.
-- ---------------------------------------------------------------------
SELECT p.codigo,
       p.nombre               AS producto,
       COUNT(DISTINCT o.id)   AS ordenes_distintas,
       COUNT(DISTINCT i.id)   AS inspecciones_distintas
FROM productos p
LEFT JOIN ordenes_produccion   o ON o.producto_id = p.id
LEFT JOIN inspecciones_calidad i ON i.orden_id    = o.id
GROUP BY p.id, p.codigo, p.nombre
ORDER BY p.codigo;
