-- =====================================================================
--  3.8  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Calcule el avance de inspección de cada orden, incluidas las órdenes sin
--              inspecciones.
-- Explicación: Avance = inspeccionadas / planificada × 100 (regla 10). Las inspecciones
--              se agregan antes del JOIN y COALESCE deja 0 % a las órdenes sin
--              inspecciones. Se multiplica por 100.0 para evitar la división entera.
-- Prueba:      Con los datos de prueba → OP-2026-001 100 %, OP-2026-003 37.50 %,
--              OP-2026-009 60 %, el resto 0 %.
-- ---------------------------------------------------------------------
SELECT o.codigo AS orden,
       o.estado,
       o.cantidad_planificada,
       COALESCE(i.inspeccionadas, 0) AS unidades_inspeccionadas,
       ROUND(COALESCE(i.inspeccionadas, 0) * 100.0 / o.cantidad_planificada, 2) AS avance_inspeccion_pct
FROM ordenes_produccion o
LEFT JOIN (SELECT orden_id, SUM(unidades_inspeccionadas) AS inspeccionadas
           FROM inspecciones_calidad GROUP BY orden_id) i ON i.orden_id = o.id
ORDER BY o.codigo;
