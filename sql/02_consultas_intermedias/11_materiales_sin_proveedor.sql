-- =====================================================================
--  2.11  Consultas SQL intermedias
-- =====================================================================
-- Enunciado:   Liste los materiales que no tengan proveedores asociados.
-- Explicación: NOT EXISTS es la forma segura de una antijoin: no falla con NULL como
--              NOT IN.
-- Prueba:      Con los datos de prueba → MAT-011 Entretela fusionable.
-- ---------------------------------------------------------------------
SELECT m.codigo, m.nombre AS material, m.estado
FROM materiales m
WHERE NOT EXISTS (
    SELECT 1 FROM proveedor_material pm WHERE pm.material_id = m.id
)
ORDER BY m.codigo;
