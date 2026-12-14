-- =====================================================================
--  3.12  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Clasifique las órdenes según su tasa de rechazo: baja para menos de 5 %,
--              media desde 5 % hasta menos de 15 % y alta desde 15 %; indique «sin
--              información» si no hay inspecciones.
-- Explicación: CASE evaluado en orden: primero el caso NULL (sin inspecciones) y luego
--              los umbrales. La comparación se hace con la tasa sin redondear para no
--              mover órdenes de rango.
-- Prueba:      Con los datos de prueba → 001 y 003 baja, 009 media, 002 alta, el resto
--              «sin información».
-- ---------------------------------------------------------------------
WITH tasas AS (
    SELECT o.id, o.codigo,
           SUM(i.unidades_rechazadas) * 100.0 / NULLIF(SUM(i.unidades_inspeccionadas), 0) AS tasa_rechazo
    FROM ordenes_produccion o
    LEFT JOIN inspecciones_calidad i ON i.orden_id = o.id
    GROUP BY o.id, o.codigo
)
SELECT codigo AS orden,
       ROUND(tasa_rechazo, 2) AS tasa_rechazo_pct,
       CASE
           WHEN tasa_rechazo IS NULL THEN 'sin información'
           WHEN tasa_rechazo <  5    THEN 'baja'
           WHEN tasa_rechazo <  15   THEN 'media'
           ELSE                           'alta'
       END AS clasificacion
FROM tasas
ORDER BY codigo;
