-- =====================================================================
--  4.7  Vistas y vistas materializadas
-- =====================================================================
-- Enunciado:   Registre una inspección de prueba, consulte la vista materializada antes
--              y después de REFRESH MATERIALIZED VIEW y explique el resultado.
-- Explicación: Requiere haber ejecutado 4.6. Todo va dentro de una transacción que
--              termina en ROLLBACK, para que la inspección de prueba no quede en los
--              datos del taller (cambie ROLLBACK por COMMIT si quiere conservarla).
--   Resultado: la consulta 2 (después del INSERT, antes del REFRESH) sigue sin
--   mostrar a PRD-006, porque la vista materializada es una copia guardada del
--   resultado. Solo después de REFRESH (consulta 3) aparece la fila de PRD-006
--   con 25 inspeccionadas / 24 aprobadas / 1 rechazada. La vista normal
--   vw_calidad_por_orden (4.5) sí lo ve de inmediato porque se recalcula en
--   cada consulta.
-- Prueba:      Con los datos de prueba → PRD-006 aparece solo después del REFRESH (25 /
--              24 / 1 en 2026-12).
-- ---------------------------------------------------------------------
BEGIN;

-- 1) Antes: PRD-006 (orden OP-2026-004, en proceso y sin inspecciones) no aparece
SELECT 'antes del insert' AS momento, *
FROM mv_calidad_producto_mes
WHERE codigo_producto = 'PRD-006';

-- Inspección de prueba
INSERT INTO inspecciones_calidad (orden_id, inspector_id, fecha_inspeccion,
                                  unidades_inspeccionadas, unidades_aprobadas, unidades_rechazadas, observacion)
SELECT o.id, op.id, TIMESTAMPTZ '2026-12-10 10:00', 25, 24, 1, 'Inspección de prueba ejercicio 4.7'
FROM ordenes_produccion o, operarios op
WHERE o.codigo = 'OP-2026-004' AND op.documento = '1008';

-- 2) Después del INSERT, sin refrescar: la vista materializada no cambia
SELECT 'insert sin refresh' AS momento, *
FROM mv_calidad_producto_mes
WHERE codigo_producto = 'PRD-006';

-- La vista normal sí refleja el cambio inmediatamente
SELECT 'vista normal' AS momento, orden, unidades_inspeccionadas, tasa_aprobacion_pct
FROM vw_calidad_por_orden
WHERE orden = 'OP-2026-004';

REFRESH MATERIALIZED VIEW mv_calidad_producto_mes;

-- 3) Después del REFRESH: aparece la fila de PRD-006 en 2026-12
SELECT 'despues del refresh' AS momento, *
FROM mv_calidad_producto_mes
WHERE codigo_producto = 'PRD-006';

ROLLBACK;   -- deshace la inspección y también el REFRESH
