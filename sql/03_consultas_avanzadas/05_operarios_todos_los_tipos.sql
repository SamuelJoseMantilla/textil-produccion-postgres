-- =====================================================================
--  3.5  Consultas SQL avanzadas
-- =====================================================================
-- Enunciado:   Encuentre los operarios que hayan completado al menos una operación de
--              cada tipo registrado; si no existen tipos, no devuelva operarios.
-- Explicación: División relacional con doble NOT EXISTS: un operario califica si no
--              existe ningún tipo que no haya completado. Si tipos_operacion está
--              vacía, el doble NOT EXISTS sería verdadero para todos; por eso se exige
--              además EXISTS (SELECT 1 FROM tipos_operacion).
-- Prueba:      Con los datos de prueba → Kevin Suárez Mantilla (línea modular).
-- ---------------------------------------------------------------------
SELECT o.documento,
       o.nombres || ' ' || o.apellidos AS operario
FROM operarios o
WHERE EXISTS (SELECT 1 FROM tipos_operacion)
  AND NOT EXISTS (
        SELECT 1
        FROM tipos_operacion t
        WHERE NOT EXISTS (
              SELECT 1
              FROM operaciones op
              WHERE op.operario_id       = o.id
                AND op.tipo_operacion_id = t.id
                AND op.estado            = 'completada'
        )
  )
ORDER BY operario;
