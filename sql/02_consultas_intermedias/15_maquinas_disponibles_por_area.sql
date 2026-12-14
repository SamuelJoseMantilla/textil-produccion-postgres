-- =====================================================================
--  2.15  Consultas SQL intermedias
-- =====================================================================
-- Enunciado:   Muestre cada área y la cantidad de máquinas disponibles, incluidas las
--              áreas sin máquinas disponibles.
-- Explicación: LEFT JOIN desde areas con el estado 'disponible' en el ON.
-- Prueba:      Con los datos de prueba → Confección 2; Acabado, Corte, Empaque y Línea
--              modular 1; Calidad y Diseño 0.
-- ---------------------------------------------------------------------
SELECT a.nombre    AS area,
       COUNT(m.id) AS maquinas_disponibles
FROM areas a
LEFT JOIN maquinas m
       ON m.area_id = a.id
      AND m.estado  = 'disponible'
GROUP BY a.id, a.nombre
ORDER BY maquinas_disponibles DESC, a.nombre;
