-- =====================================================================
--  3.9  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Determine el producto con mayor cantidad de unidades aprobadas en cada
--              mes de inspección, mostrando todos los empates.
-- Explicación: Se agrupa por mes (date_trunc) y producto, y RANK() particionado por mes
--              deja en 1 a todos los empatados.
-- Prueba:      Con los datos de prueba → 2026-09 PRD-001 (96), 2026-10 PRD-004 (40),
--              2026-11 PRD-001 (55), 2026-12 PRD-001 (55).
-- ---------------------------------------------------------------------
WITH por_mes AS (
    SELECT date_trunc('month', i.fecha_inspeccion)::date AS mes,
           o.producto_id,
           SUM(i.unidades_aprobadas) AS aprobadas
    FROM inspecciones_calidad i
    JOIN ordenes_produccion o ON o.id = i.orden_id
    GROUP BY 1, 2
),
ranking AS (
    SELECT pm.*, RANK() OVER (PARTITION BY pm.mes ORDER BY pm.aprobadas DESC) AS puesto
    FROM por_mes pm
)
SELECT to_char(r.mes, 'YYYY-MM') AS mes,
       p.codigo, p.nombre AS producto,
       r.aprobadas
FROM ranking r
JOIN productos p ON p.id = r.producto_id
WHERE r.puesto = 1
ORDER BY r.mes, p.codigo;
