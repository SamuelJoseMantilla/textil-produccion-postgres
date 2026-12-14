-- =====================================================================
--  3.21  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Consulte la inspección más reciente por orden, mostrando todos los
--              empates.
-- Explicación: RANK() particionado por orden y ordenado por fecha descendente. A
--              diferencia de DISTINCT ON o ROW_NUMBER, devuelve todas las inspecciones
--              que comparten la fecha máxima.
-- Prueba:      Con los datos de prueba → 5 filas: OP-2026-009 devuelve dos inspecciones
--              empatadas (2026-12-02 09:00).
-- ---------------------------------------------------------------------
WITH ranking AS (
    SELECT i.*,
           RANK() OVER (PARTITION BY i.orden_id ORDER BY i.fecha_inspeccion DESC) AS puesto
    FROM inspecciones_calidad i
)
SELECT o.codigo AS orden,
       r.id     AS inspeccion,
       r.fecha_inspeccion,
       ope.nombres || ' ' || ope.apellidos AS inspector,
       r.unidades_inspeccionadas, r.unidades_aprobadas, r.unidades_rechazadas,
       r.observacion
FROM ranking r
JOIN ordenes_produccion o ON o.id   = r.orden_id
JOIN operarios        ope ON ope.id = r.inspector_id
WHERE r.puesto = 1
ORDER BY o.codigo, r.id;
