-- =====================================================================
--  3.20  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Identifique las órdenes en proceso que tengan al menos una operación
--              completada de cada tipo de operación; si no existen tipos, no devuelva
--              órdenes.
-- Explicación: División relacional con doble NOT EXISTS, igual que 3.05, más EXISTS
--              sobre tipos_operacion para el caso de catálogo vacío.
-- Prueba:      Con los datos de prueba → OP-2026-009.
-- ---------------------------------------------------------------------
SELECT o.codigo AS orden, p.nombre AS producto
FROM ordenes_produccion o
JOIN productos p ON p.id = o.producto_id
WHERE o.estado = 'en_proceso'
  AND EXISTS (SELECT 1 FROM tipos_operacion)
  AND NOT EXISTS (
        SELECT 1
        FROM tipos_operacion t
        WHERE NOT EXISTS (
              SELECT 1
              FROM operaciones op
              WHERE op.orden_id          = o.id
                AND op.tipo_operacion_id = t.id
                AND op.estado            = 'completada'
        )
  )
ORDER BY o.codigo;
