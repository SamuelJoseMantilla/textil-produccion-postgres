-- =====================================================================
--  4.8  Vistas y vistas materializadas
-- =====================================================================
-- Enunciado:   Proponga índices para consultar la vista materializada por producto y
--              mes; analice mediante EXPLAIN si se utilizan con los datos de prueba.
-- Explicación: Requiere haber ejecutado 4.6.
--   * ux_mv_calidad_producto_mes (producto_id, mes) es UNIQUE: cubre la búsqueda
--     por producto y por producto + mes y, además, permite
--     REFRESH MATERIALIZED VIEW CONCURRENTLY (que exige un índice único) para
--     refrescar sin bloquear las lecturas.
--   * ix_mv_calidad_mes (mes) sirve para filtrar solo por mes, porque un índice
--     compuesto no se aprovecha bien si se filtra solo por su segunda columna.
--   Análisis: con los datos de prueba la vista tiene muy pocas filas (cabe en
--   una sola página), así que el planificador elige Seq Scan aunque existan los
--   índices: leer una página es más barato que recorrer el índice. Al
--   desactivar temporalmente enable_seqscan se ve que el índice sí es usable
--   (Index Scan / Bitmap Index Scan). Con miles de filas el planificador lo
--   elegiría por sí solo.
-- Prueba:      Con los datos de prueba → Seq Scan con los datos reales; Index Scan con
--              enable_seqscan = off.
-- ---------------------------------------------------------------------
CREATE UNIQUE INDEX IF NOT EXISTS ux_mv_calidad_producto_mes
    ON mv_calidad_producto_mes (producto_id, mes);

CREATE INDEX IF NOT EXISTS ix_mv_calidad_mes
    ON mv_calidad_producto_mes (mes);

ANALYZE mv_calidad_producto_mes;

-- 1) Plan con los datos de prueba (normalmente Seq Scan por el tamaño)
EXPLAIN (ANALYZE, COSTS, BUFFERS)
SELECT * FROM mv_calidad_producto_mes
WHERE producto_id = (SELECT id FROM productos WHERE codigo = 'PRD-001')
  AND mes = DATE '2026-11-01';

EXPLAIN (ANALYZE, COSTS, BUFFERS)
SELECT * FROM mv_calidad_producto_mes
WHERE mes = DATE '2026-12-01';

-- 2) Solo para demostrar que los índices son utilizables
SET enable_seqscan = off;

EXPLAIN (ANALYZE, COSTS, BUFFERS)
SELECT * FROM mv_calidad_producto_mes
WHERE producto_id = (SELECT id FROM productos WHERE codigo = 'PRD-001')
  AND mes = DATE '2026-11-01';

EXPLAIN (ANALYZE, COSTS, BUFFERS)
SELECT * FROM mv_calidad_producto_mes
WHERE mes = DATE '2026-12-01';

RESET enable_seqscan;

-- 3) Con el índice único ya se puede refrescar sin bloquear lecturas
REFRESH MATERIALIZED VIEW CONCURRENTLY mv_calidad_producto_mes;
