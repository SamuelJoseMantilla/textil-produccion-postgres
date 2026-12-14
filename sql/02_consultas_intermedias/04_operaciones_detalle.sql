-- =====================================================================
--  2.4  Consultas SQL intermedias
-- =====================================================================
-- Enunciado:   Consulte las operaciones indicando orden, tipo, área, operario y
--              máquina, incluidas las operaciones sin máquina.
-- Explicación: La máquina es opcional, así que se une con LEFT JOIN; el resto son INNER
--              JOIN porque son FK obligatorias. COALESCE muestra «sin máquina».
-- Prueba:      Con los datos de prueba → 19 operaciones; 5 muestran «sin máquina» (p.
--              ej. el empaque de OP-2026-001).
-- ---------------------------------------------------------------------
SELECT op.id                               AS operacion,
       o.codigo                            AS orden,
       t.nombre                            AS tipo,
       a.nombre                            AS area,
       ope.nombres || ' ' || ope.apellidos AS operario,
       COALESCE(m.codigo || ' - ' || m.nombre, 'sin máquina') AS maquina,
       op.estado
FROM operaciones op
JOIN ordenes_produccion o ON o.id   = op.orden_id
JOIN tipos_operacion    t ON t.id   = op.tipo_operacion_id
JOIN areas              a ON a.id   = op.area_id
JOIN operarios        ope ON ope.id = op.operario_id
LEFT JOIN maquinas      m ON m.id   = op.maquina_id
ORDER BY o.codigo, t.orden_presentacion, op.id;
