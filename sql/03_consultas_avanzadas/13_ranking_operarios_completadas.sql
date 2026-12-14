-- =====================================================================
--  3.13  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Genere un ranking de operarios según la cantidad de operaciones
--              completadas en un período de finalización indicado; asigne el mismo
--              puesto a los empates.
-- Explicación: DENSE_RANK() da el mismo puesto a los empates sin saltar números (1, 2,
--              2, 3). Con RANK() serían 1, 2, 2, 4; ambos cumplen el enunciado. Se
--              incluyen los operarios sin operaciones en el período (0), que comparten
--              el último puesto.
-- Prueba:      Con los datos de prueba → Kevin puesto 1; cinco operarios empatados en
--              el puesto 2; Andrés 3; tres en 0 en el puesto 4.
-- ---------------------------------------------------------------------
WITH parametros AS (
    SELECT DATE '2026-09-01' AS desde,
           DATE '2026-11-30' AS hasta
),
conteo AS (
    SELECT o.id,
           o.nombres || ' ' || o.apellidos AS operario,
           COUNT(op.id) AS completadas
    FROM operarios o
    CROSS JOIN parametros pa
    LEFT JOIN operaciones op
           ON op.operario_id = o.id
          AND op.estado = 'completada'
          AND op.fecha_finalizacion >= pa.desde
          AND op.fecha_finalizacion <  pa.hasta + 1
    GROUP BY o.id, o.nombres, o.apellidos
)
SELECT DENSE_RANK() OVER (ORDER BY completadas DESC) AS puesto,
       operario,
       completadas
FROM conteo
ORDER BY puesto, operario;
