-- =====================================================================
--  1. CONSULTAS SQL BÁSICAS (15)
--  Base: produccion_textil (01_esquema.sql + 02_datos_prueba.sql)
--  Los valores "suministrados" por el enunciado van como literales de
--  ejemplo; cámbielos para probar otros casos.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1.1 Todos los registros de materiales con su información disponible
-- ---------------------------------------------------------------------
SELECT *
FROM materiales
ORDER BY codigo;

-- ---------------------------------------------------------------------
-- 1.2 Nombre (razón social), correo y teléfono de todos los proveedores
-- ---------------------------------------------------------------------
SELECT razon_social, correo, telefono
FROM proveedores
ORDER BY razon_social;

-- ---------------------------------------------------------------------
-- 1.3 Operarios activos: nombres, apellidos y fecha de vinculación
-- ---------------------------------------------------------------------
SELECT nombres, apellidos, fecha_vinculacion
FROM operarios
WHERE estado = 'activo'
ORDER BY apellidos, nombres;

-- ---------------------------------------------------------------------
-- 1.4 Productos activos ordenados alfabéticamente por nombre
-- ---------------------------------------------------------------------
SELECT codigo, nombre, descripcion
FROM productos
WHERE estado = 'activo'
ORDER BY nombre, codigo;

-- ---------------------------------------------------------------------
-- 1.5 Materiales cuyo nombre contiene una palabra (sin distinguir
--     mayúsculas). ILIKE es el LIKE insensible a mayúsculas de PostgreSQL.
-- ---------------------------------------------------------------------
SELECT codigo, nombre, existencia_actual
FROM materiales
WHERE nombre ILIKE '%' || 'TELA' || '%'      -- palabra suministrada
ORDER BY nombre;

-- ---------------------------------------------------------------------
-- 1.6 Proveedores ordenados por ciudad y razón social.
--     La ciudad está en el catálogo "ciudades"; LEFT JOIN para no perder
--     proveedores sin ciudad (quedan al final con NULLS LAST).
-- ---------------------------------------------------------------------
SELECT c.nombre AS ciudad, p.razon_social, p.correo, p.telefono
FROM proveedores p
LEFT JOIN ciudades c ON c.id = p.ciudad_id
ORDER BY c.nombre NULLS LAST, p.razon_social;

-- ---------------------------------------------------------------------
-- 1.7 Órdenes con cantidad planificada dentro de un intervalo (incluye
--     extremos: BETWEEN es inclusivo).
-- ---------------------------------------------------------------------
SELECT codigo, cantidad_planificada, estado
FROM ordenes_produccion
WHERE cantidad_planificada BETWEEN 50 AND 100
ORDER BY cantidad_planificada, codigo;

-- ---------------------------------------------------------------------
-- 1.8 Máquinas en mantenimiento
-- ---------------------------------------------------------------------
SELECT codigo, nombre, area_id
FROM maquinas
WHERE estado = 'en_mantenimiento'
ORDER BY codigo;

-- ---------------------------------------------------------------------
-- 1.9 Proveedores sin teléfono registrado
--     (se considera también la cadena vacía como "sin teléfono").
-- ---------------------------------------------------------------------
SELECT razon_social, correo
FROM proveedores
WHERE telefono IS NULL OR btrim(telefono) = ''
ORDER BY razon_social;

-- ---------------------------------------------------------------------
-- 1.10 Órdenes de un producto identificado por su clave primaria
-- ---------------------------------------------------------------------
SELECT codigo, cantidad_planificada, estado, fecha_creacion, fecha_prevista
FROM ordenes_produccion
WHERE producto_id = 2                         -- id del producto
ORDER BY fecha_creacion;

-- ---------------------------------------------------------------------
-- 1.11 Operaciones en proceso ordenadas por fecha de inicio
-- ---------------------------------------------------------------------
SELECT id, orden_id, tipo_operacion_id, area_id, operario_id, maquina_id, fecha_inicio
FROM operaciones
WHERE estado = 'en_proceso'
ORDER BY fecha_inicio, id;

-- ---------------------------------------------------------------------
-- 1.12 Órdenes creadas dentro de un intervalo de fechas (ambos límites
--     incluidos). fecha_creacion es TIMESTAMPTZ: para incluir TODO el
--     último día se usa "< fecha_fin + 1 día" (intervalo semiabierto),
--     que además aprovecha el índice ix_ordenes_fecha_creacion.
-- ---------------------------------------------------------------------
SELECT codigo, producto_id, estado, fecha_creacion
FROM ordenes_produccion
WHERE fecha_creacion >= DATE '2026-10-01'
  AND fecha_creacion <  DATE '2026-11-05' + 1
ORDER BY fecha_creacion;

-- ---------------------------------------------------------------------
-- 1.13 Ciudades diferentes de los proveedores, sin nulos
-- ---------------------------------------------------------------------
SELECT DISTINCT c.nombre AS ciudad
FROM proveedores p
JOIN ciudades c ON c.id = p.ciudad_id          -- el INNER JOIN ya descarta ciudad_id NULL
ORDER BY ciudad;

-- ---------------------------------------------------------------------
-- 1.14 Órdenes cuyo estado pertenece a una lista
-- ---------------------------------------------------------------------
SELECT codigo, estado, fecha_prevista
FROM ordenes_produccion
WHERE estado IN ('planificada', 'en_proceso')
ORDER BY estado, codigo;

-- ---------------------------------------------------------------------
-- 1.15 Los 5 materiales con mayor existencia en una unidad de medida,
--      desempate por código. No se mezclan unidades distintas.
-- ---------------------------------------------------------------------
SELECT m.codigo, m.nombre, m.existencia_actual, u.simbolo AS unidad
FROM materiales m
JOIN unidades_medida u ON u.id = m.unidad_medida_id
WHERE u.simbolo = 'und'                       -- unidad suministrada
ORDER BY m.existencia_actual DESC, m.codigo
LIMIT 5;
