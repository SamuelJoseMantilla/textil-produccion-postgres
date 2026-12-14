-- =====================================================================
--  3.23  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Genere por producto y período de inspección un informe con unidades
--              inspeccionadas, aprobadas, rechazadas y tasas de aprobación y rechazo.
-- Explicación: Período = mes de la fecha de inspección (date_trunc). Las tasas se
--              calculan sobre las sumas del grupo, no promediando tasas.
-- Prueba:      Con los datos de prueba → 5 filas; PRD-004 2026-10: 50 / 40 / 10, 80 % /
--              20 %.
-- ---------------------------------------------------------------------
SELECT p.codigo, p.nombre AS producto,
       to_char(date_trunc('month', i.fecha_inspeccion), 'YYYY-MM') AS periodo,
       SUM(i.unidades_inspeccionadas) AS inspeccionadas,
       SUM(i.unidades_aprobadas)      AS aprobadas,
       SUM(i.unidades_rechazadas)     AS rechazadas,
       ROUND(SUM(i.unidades_aprobadas)  * 100.0 / SUM(i.unidades_inspeccionadas), 2) AS tasa_aprobacion_pct,
       ROUND(SUM(i.unidades_rechazadas) * 100.0 / SUM(i.unidades_inspeccionadas), 2) AS tasa_rechazo_pct
FROM inspecciones_calidad i
JOIN ordenes_produccion o ON o.id = i.orden_id
JOIN productos          p ON p.id = o.producto_id
GROUP BY p.id, p.codigo, p.nombre, date_trunc('month', i.fecha_inspeccion)
ORDER BY p.codigo, periodo;
