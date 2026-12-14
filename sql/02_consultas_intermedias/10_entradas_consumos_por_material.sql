-- =====================================================================
--  2.10  Consultas SQL intermedias
-- =====================================================================
-- Enunciado:   Calcule para cada material el total de entradas y consumos por separado,
--              incluyendo materiales sin movimientos y mostrando su unidad.
-- Explicación: Si se unieran entradas y consumos directamente, cada entrada se
--              repetiría por cada consumo y las sumas se multiplicarían. Por eso cada
--              movimiento se agrega primero en su propia subconsulta (una fila por
--              material) y luego se une con LEFT JOIN; COALESCE pone 0 a los materiales
--              sin movimientos.
-- Prueba:      Con los datos de prueba → MAT-001: 800 entradas / 550 consumos; MAT-010,
--              MAT-011 y MAT-012 en 0.
-- ---------------------------------------------------------------------
SELECT m.codigo,
       m.nombre                      AS material,
       um.simbolo                    AS unidad,
       COALESCE(e.total_entradas, 0) AS total_entradas,
       COALESCE(c.total_consumos, 0) AS total_consumos,
       m.existencia_actual
FROM materiales m
JOIN unidades_medida um ON um.id = m.unidad_medida_id
LEFT JOIN (SELECT material_id, SUM(cantidad) AS total_entradas
           FROM entradas_inventario GROUP BY material_id) e ON e.material_id = m.id
LEFT JOIN (SELECT material_id, SUM(cantidad) AS total_consumos
           FROM consumos_material   GROUP BY material_id) c ON c.material_id = m.id
ORDER BY m.codigo;
