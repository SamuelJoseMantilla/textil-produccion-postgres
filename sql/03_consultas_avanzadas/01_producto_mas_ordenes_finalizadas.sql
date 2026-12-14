-- =====================================================================
--  3.1  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Identifique el producto o productos con la mayor cantidad de órdenes
--              finalizadas durante un período indicado.
-- Explicación: Se filtra por fecha_real_finalizacion (regla 11) con un intervalo que
--              incluye ambos días: >= desde y < hasta + 1 día, para cubrir todo el
--              último día aunque la columna tenga hora. RANK() asigna 1 a todos los
--              empatados en el máximo.
-- Prueba:      Con los datos de prueba → Período sep–oct 2026: empate entre PRD-001 y
--              PRD-004 con 1 orden cada uno.
-- ---------------------------------------------------------------------
WITH parametros AS (
    SELECT DATE '2026-09-01' AS desde,
           DATE '2026-10-31' AS hasta
),
finalizadas AS (
    SELECT o.producto_id, COUNT(*) AS ordenes_finalizadas
    FROM ordenes_produccion o, parametros pa
    WHERE o.estado = 'finalizada'
      AND o.fecha_real_finalizacion >= pa.desde
      AND o.fecha_real_finalizacion <  pa.hasta + 1
    GROUP BY o.producto_id
),
ranking AS (
    SELECT f.*, RANK() OVER (ORDER BY f.ordenes_finalizadas DESC) AS puesto
    FROM finalizadas f
)
SELECT p.codigo, p.nombre AS producto, r.ordenes_finalizadas
FROM ranking r
JOIN productos p ON p.id = r.producto_id
WHERE r.puesto = 1
ORDER BY p.codigo;
