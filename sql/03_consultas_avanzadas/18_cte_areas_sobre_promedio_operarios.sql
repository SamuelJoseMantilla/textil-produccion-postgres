-- =====================================================================
--  3.18  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Utilice un CTE para calcular la cantidad de operarios activos por área y
--              seleccionar las áreas que superen el promedio general, incluidas las
--              áreas sin operarios activos.
-- Explicación: El CTE cuenta con LEFT JOIN, por lo que las áreas sin operarios activos
--              aportan 0 al promedio general. Un segundo CTE calcula el promedio una
--              sola vez.
-- Prueba:      Con los datos de prueba → Promedio 1.29 (9 / 7 áreas): Calidad,
--              Confección y Corte.
-- ---------------------------------------------------------------------
WITH operarios_por_area AS (
    SELECT a.id, a.nombre, COUNT(o.id) AS operarios_activos
    FROM areas a
    LEFT JOIN operarios o
           ON o.area_id = a.id
          AND o.estado  = 'activo'
    GROUP BY a.id, a.nombre
),
promedio AS (
    SELECT AVG(operarios_activos) AS promedio_general FROM operarios_por_area
)
SELECT opa.nombre AS area,
       opa.operarios_activos,
       ROUND(pr.promedio_general, 2) AS promedio_general
FROM operarios_por_area opa
CROSS JOIN promedio pr
WHERE opa.operarios_activos > pr.promedio_general
ORDER BY opa.operarios_activos DESC, opa.nombre;
