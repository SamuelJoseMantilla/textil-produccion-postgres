-- =====================================================================
--  2.6  Consultas SQL intermedias
-- =====================================================================
-- Enunciado:   Identifique las áreas con más de una cantidad indicada de operarios
--              activos.
-- Explicación: El parámetro se define en el CTE parametros (cámbielo ahí). El filtro de
--              estado va en WHERE y la comparación del conteo en HAVING.
-- Prueba:      Con los datos de prueba → Con cantidad_minima = 1: Calidad, Confección y
--              Corte (2 activos cada una).
-- ---------------------------------------------------------------------
WITH parametros AS (
    SELECT 1 AS cantidad_minima          -- «más de» esta cantidad
)
SELECT a.nombre    AS area,
       COUNT(o.id) AS operarios_activos
FROM areas a
JOIN operarios o ON o.area_id = a.id AND o.estado = 'activo'
GROUP BY a.id, a.nombre
HAVING COUNT(o.id) > (SELECT cantidad_minima FROM parametros)
ORDER BY operarios_activos DESC, a.nombre;
