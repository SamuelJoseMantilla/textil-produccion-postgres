-- =====================================================================
--  2.16  Consultas SQL intermedias
-- =====================================================================
-- Enunciado:   Identifique las máquinas que no hayan sido asignadas a ninguna
--              operación.
-- Explicación: NOT EXISTS sobre operaciones.maquina_id (que admite NULL; por eso no se
--              usa NOT IN).
-- Prueba:      Con los datos de prueba → CNF-03, CRT-02 y EMP-01.
-- ---------------------------------------------------------------------
SELECT m.codigo, m.nombre AS maquina, a.nombre AS area, m.estado
FROM maquinas m
JOIN areas a ON a.id = m.area_id
WHERE NOT EXISTS (
    SELECT 1 FROM operaciones op WHERE op.maquina_id = m.id
)
ORDER BY m.codigo;
