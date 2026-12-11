-- =====================================================================
--  Sistema de Producción Textil - Datos de prueba
--  Archivo: 02_datos_prueba.sql
--
--  Cubre lo pedido en la regla de negocio 13:
--   - Órdenes en los 4 estados (planificada, en_proceso, finalizada, cancelada)
--   - Materiales sin movimientos y materiales con existencia baja
--   - Operaciones sin máquina, órdenes sin operaciones y sin inspecciones
--   - Inspecciones con unidades aprobadas y rechazadas (tasas baja/media/alta)
--   - Empates en fecha de inspección, proveedores sin teléfono / sin ciudad,
--     categorías sin productos, áreas sin operarios, máquinas sin asignar.
--
--  Las claves se resuelven por códigos naturales (no se asumen IDs).
-- =====================================================================

SET client_encoding = 'UTF8';
SET timezone = 'America/Bogota';

BEGIN;

-- ---------------------------------------------------------------------
-- Catálogos generales
-- ---------------------------------------------------------------------
INSERT INTO tipos_identificacion (codigo, nombre) VALUES
    ('NIT', 'Número de Identificación Tributaria'),
    ('CC',  'Cédula de ciudadanía'),
    ('CE',  'Cédula de extranjería'),
    ('PAS', 'Pasaporte');

INSERT INTO departamentos (nombre) VALUES
    ('Santander'), ('Antioquia'), ('Cundinamarca'), ('Atlántico'), ('Valle del Cauca');

INSERT INTO ciudades (departamento_id, nombre)
SELECT d.id, v.ciudad
FROM (VALUES
    ('Santander',       'Bucaramanga'),
    ('Santander',       'Floridablanca'),
    ('Antioquia',       'Medellín'),
    ('Cundinamarca',    'Bogotá'),
    ('Atlántico',       'Barranquilla'),
    ('Valle del Cauca', 'Cali')
) AS v (departamento, ciudad)
JOIN departamentos d ON d.nombre = v.departamento;

INSERT INTO unidades_medida (nombre, simbolo) VALUES
    ('metro',     'm'),
    ('kilogramo', 'kg'),
    ('unidad',    'und'),
    ('cono',      'cono');

INSERT INTO tallas (codigo, nombre, orden_presentacion) VALUES
    ('XS', 'Extra pequeña', 1),
    ('S',  'Pequeña',       2),
    ('M',  'Mediana',       3),
    ('L',  'Grande',        4),
    ('XL', 'Extra grande',  5);

INSERT INTO colores (nombre, codigo_hex) VALUES
    ('Blanco',      '#FFFFFF'),
    ('Negro',       '#000000'),
    ('Azul oscuro', '#1F2A44'),
    ('Gris',        '#8A8D91'),
    ('Verde',       '#2E7D5B');

-- ---------------------------------------------------------------------
-- Proveedores (P2 y P5 sin teléfono, P7 sin ciudad, P6 inactivo)
-- ---------------------------------------------------------------------
INSERT INTO proveedores (tipo_identificacion_id, numero_identificacion, razon_social, correo, telefono, ciudad_id, estado, fecha_registro)
SELECT ti.id, v.numero, v.razon, v.correo, v.telefono, c.id, v.estado, v.fecha::timestamptz
FROM (VALUES
    ('NIT', '900123456-1', 'Textiles del Oriente S.A.S.',       'ventas@textilesoriente.com',  '6076345678', 'Bucaramanga',   'activo',   '2026-08-01 09:00'),
    ('NIT', '800987654-3', 'Hilos y Botones Ltda.',             'contacto@hilosybotones.co',   NULL,         'Medellín',      'activo',   '2026-08-01 10:00'),
    ('NIT', '901456789-0', 'Insumos Confección Andina S.A.S.',  'info@insumosandina.com',      '6012345678', 'Bogotá',        'activo',   '2026-08-02 11:00'),
    ('CC',  '1098765432',  'Ramiro Castillo Duarte',            'ramiro.castillo@gmail.com',   '3157654321', 'Floridablanca', 'activo',   '2026-08-03 08:30'),
    ('NIT', '860555444-2', 'Empaques del Caribe S.A.',          'pedidos@empaquescaribe.com',  NULL,         'Barranquilla',  'activo',   '2026-08-04 14:00'),
    ('NIT', '890222333-5', 'Telas Pacífico S.A.S.',             'comercial@telaspacifico.com', '6024445566', 'Cali',          'inactivo', '2026-08-05 09:15'),
    ('CE',  '456789',      'Global Fabrics Import',             'sales@globalfabrics.com',     '3009998877', NULL,            'activo',   '2026-08-06 16:00')
) AS v (tipo, numero, razon, correo, telefono, ciudad, estado, fecha)
JOIN tipos_identificacion ti ON ti.codigo = v.tipo
LEFT JOIN ciudades c ON c.nombre = v.ciudad;

-- ---------------------------------------------------------------------
-- Materiales (MAT-010, MAT-011, MAT-012 sin movimientos; MAT-011 sin proveedor)
-- ---------------------------------------------------------------------
INSERT INTO categorias_material (nombre) VALUES
    ('Telas'), ('Hilos'), ('Botones y cierres'), ('Etiquetas y empaques'), ('Otros insumos');

INSERT INTO materiales (codigo, nombre, categoria_material_id, unidad_medida_id, existencia_minima, estado, fecha_registro)
SELECT v.codigo, v.nombre, cm.id, um.id, v.minimo, v.estado, '2026-08-10 08:00'::timestamptz
FROM (VALUES
    ('MAT-001', 'Tela algodón jersey 180 g',        'Telas',                'm',    100.000, 'activo'),
    ('MAT-002', 'Tela dril 100% algodón',           'Telas',                'm',     80.000, 'activo'),
    ('MAT-003', 'Tela antifluido quirúrgica',       'Telas',                'm',     50.000, 'activo'),
    ('MAT-004', 'Hilo poliéster blanco 5000 yd',    'Hilos',                'cono',  10.000, 'activo'),
    ('MAT-005', 'Hilo poliéster negro 5000 yd',     'Hilos',                'cono',   5.000, 'activo'),
    ('MAT-006', 'Botón 4 huecos 15 mm',             'Botones y cierres',    'und',  500.000, 'activo'),
    ('MAT-007', 'Cierre metálico 18 cm',            'Botones y cierres',    'und',  100.000, 'activo'),
    ('MAT-008', 'Etiqueta tejida de marca',         'Etiquetas y empaques', 'und',  300.000, 'activo'),
    ('MAT-009', 'Bolsa plástica de empaque',        'Etiquetas y empaques', 'und',  250.000, 'activo'),
    ('MAT-010', 'Elástico plano 3 cm',              'Otros insumos',        'm',     50.000, 'activo'),
    ('MAT-011', 'Entretela fusionable',             'Telas',                'm',     20.000, 'activo'),
    ('MAT-012', 'Tinta para estampado textil',      'Otros insumos',        'kg',     0.000, 'inactivo')
) AS v (codigo, nombre, categoria, simbolo, minimo, estado)
JOIN categorias_material cm ON cm.nombre = v.categoria
JOIN unidades_medida um ON um.simbolo = v.simbolo;

INSERT INTO proveedor_material (proveedor_id, material_id, fecha_asociacion)
SELECT p.id, m.id, '2026-08-15 08:00'::timestamptz
FROM (VALUES
    ('900123456-1', 'MAT-001'), ('900123456-1', 'MAT-002'), ('900123456-1', 'MAT-003'),
    ('800987654-3', 'MAT-004'), ('800987654-3', 'MAT-005'), ('800987654-3', 'MAT-006'), ('800987654-3', 'MAT-007'),
    ('901456789-0', 'MAT-008'), ('901456789-0', 'MAT-004'), ('901456789-0', 'MAT-010'),
    ('1098765432',  'MAT-006'),
    ('860555444-2', 'MAT-009'),
    ('890222333-5', 'MAT-001'),
    ('456789',      'MAT-003'), ('456789', 'MAT-012')
) AS v (numero, material)
JOIN proveedores p ON p.numero_identificacion = v.numero
JOIN materiales  m ON m.codigo = v.material;

-- ---------------------------------------------------------------------
-- Productos (categoría "Chaquetas" sin productos; PRD-007 inactivo sin órdenes;
-- PRD-001 y PRD-002 comparten categoría y color)
-- ---------------------------------------------------------------------
INSERT INTO categorias_producto (nombre, estado) VALUES
    ('Camisetas', 'activo'), ('Pantalones', 'activo'), ('Uniformes', 'activo'), ('Chaquetas', 'activo');

INSERT INTO productos (codigo, nombre, categoria_id, descripcion, talla_id, color_id, estado, fecha_registro)
SELECT v.codigo, v.nombre, cp.id, v.descripcion, t.id, c.id, v.estado, '2026-08-20 08:00'::timestamptz
FROM (VALUES
    ('PRD-001', 'Camiseta básica cuello redondo', 'Camisetas',  'Camiseta en jersey de algodón',        'M', 'Blanco',      'activo'),
    ('PRD-002', 'Camiseta básica cuello redondo', 'Camisetas',  'Camiseta en jersey de algodón',        'L', 'Blanco',      'activo'),
    ('PRD-003', 'Camiseta tipo polo',             'Camisetas',  'Polo con tapeta de tres botones',      'M', 'Azul oscuro', 'activo'),
    ('PRD-004', 'Pantalón dril clásico',          'Pantalones', 'Pantalón de dotación con cierre',      'L', 'Azul oscuro', 'activo'),
    ('PRD-005', 'Pantalón jogger',                'Pantalones', 'Jogger con pretina elástica',          'M', 'Gris',        'activo'),
    ('PRD-006', 'Uniforme quirúrgico',            'Uniformes',  'Conjunto antifluido para salud',       'M', 'Verde',       'activo'),
    ('PRD-007', 'Uniforme industrial',            'Uniformes',  'Overol de trabajo (descontinuado)',    'L', 'Azul oscuro', 'inactivo')
) AS v (codigo, nombre, categoria, descripcion, talla, color, estado)
JOIN categorias_producto cp ON cp.nombre = v.categoria
JOIN tallas  t ON t.codigo = v.talla
JOIN colores c ON c.nombre = v.color;

-- ---------------------------------------------------------------------
-- Áreas, operarios y máquinas ("Diseño" sin operarios ni máquinas)
-- ---------------------------------------------------------------------
INSERT INTO areas (nombre, estado) VALUES
    ('Corte', 'activo'), ('Confección', 'activo'), ('Acabado', 'activo'), ('Empaque', 'activo'),
    ('Calidad', 'activo'), ('Línea modular', 'activo'), ('Diseño', 'inactivo');

INSERT INTO operarios (tipo_identificacion_id, documento, nombres, apellidos, correo, area_id, fecha_vinculacion, estado)
SELECT ti.id, v.documento, v.nombres, v.apellidos, v.correo, a.id, v.vinculacion::date, v.estado
FROM (VALUES
    ('1001', 'Carlos',  'Rueda Pinto',     'carlos.rueda@textil.co',     'Corte',         '2024-02-01', 'activo'),
    ('1002', 'Marta',   'Gómez Silva',     'marta.gomez@textil.co',      'Corte',         '2025-03-15', 'activo'),
    ('1003', 'Luisa',   'Pérez Ortiz',     'luisa.perez@textil.co',      'Confección',    '2023-07-10', 'activo'),
    ('1004', 'Andrés',  'Mejía Rincón',    'andres.mejia@textil.co',     'Confección',    '2024-11-04', 'activo'),
    ('1005', 'Paola',   'Díaz Herrera',    NULL,                         'Confección',    '2022-05-20', 'inactivo'),
    ('1006', 'Jorge',   'Ardila Méndez',   'jorge.ardila@textil.co',     'Acabado',       '2025-01-13', 'activo'),
    ('1007', 'Diana',   'Rojas Quintero',  'diana.rojas@textil.co',      'Empaque',       '2025-06-02', 'activo'),
    ('1008', 'Sandra',  'Villamizar León', 'sandra.villamizar@textil.co','Calidad',       '2023-09-18', 'activo'),
    ('1009', 'Óscar',   'Prada Jaimes',    'oscar.prada@textil.co',      'Calidad',       '2024-04-22', 'activo'),
    ('1010', 'Kevin',   'Suárez Mantilla', 'kevin.suarez@textil.co',     'Línea modular', '2025-08-11', 'activo')
) AS v (documento, nombres, apellidos, correo, area, vinculacion, estado)
JOIN tipos_identificacion ti ON ti.codigo = 'CC'
JOIN areas a ON a.nombre = v.area;

INSERT INTO maquinas (codigo, nombre, area_id, estado, fecha_registro)
SELECT v.codigo, v.nombre, a.id, v.estado, '2026-08-01 08:00'::timestamptz
FROM (VALUES
    ('CRT-01', 'Cortadora vertical 10"',       'Corte',         'disponible'),
    ('CRT-02', 'Cortadora circular',           'Corte',         'en_mantenimiento'),
    ('CNF-01', 'Máquina plana industrial',     'Confección',    'disponible'),
    ('CNF-02', 'Fileteadora 4 hilos',          'Confección',    'disponible'),
    ('CNF-03', 'Recubridora',                  'Confección',    'inactiva'),
    ('ACB-01', 'Plancha industrial de vapor',  'Acabado',       'disponible'),
    ('EMP-01', 'Selladora de bolsas',          'Empaque',       'disponible'),
    ('MOD-01', 'Plana electrónica multifunción','Línea modular', 'disponible')
) AS v (codigo, nombre, area, estado)
JOIN areas a ON a.nombre = v.area;

INSERT INTO tipos_operacion (nombre, orden_presentacion) VALUES
    ('Corte', 1), ('Confección', 2), ('Acabado', 3), ('Empaque', 4);

-- ---------------------------------------------------------------------
-- Órdenes de producción
-- ---------------------------------------------------------------------
INSERT INTO ordenes_produccion (codigo, producto_id, cantidad_planificada, estado, fecha_creacion, fecha_prevista, fecha_real_finalizacion)
SELECT v.codigo, p.id, v.cantidad, v.estado, v.creacion::timestamptz, v.prevista::date, v.real::timestamptz
FROM (VALUES
    ('OP-2026-001', 'PRD-001', 100, 'finalizada',  '2026-09-01 08:00', '2026-09-20', '2026-09-18 17:00'),
    ('OP-2026-002', 'PRD-004',  50, 'finalizada',  '2026-09-10 08:00', '2026-10-10', '2026-10-05 16:00'),
    ('OP-2026-003', 'PRD-003',  80, 'en_proceso',  '2026-10-15 08:00', '2026-11-15', NULL),  -- vencida, sin operaciones en proceso
    ('OP-2026-004', 'PRD-006', 120, 'en_proceso',  '2026-11-01 08:00', '2026-12-20', NULL),  -- sin inspecciones
    ('OP-2026-005', 'PRD-005',  60, 'en_proceso',  '2026-11-20 08:00', '2026-12-30', NULL),  -- sin operaciones
    ('OP-2026-006', 'PRD-002',  40, 'planificada', '2026-12-01 08:00', '2026-12-28', NULL),
    ('OP-2026-007', 'PRD-005',  30, 'cancelada',   '2026-10-01 08:00', '2026-10-30', NULL),
    ('OP-2026-008', 'PRD-004',  70, 'cancelada',   '2026-10-20 08:00', '2026-11-20', NULL),  -- PRD-004: finalizada + cancelada
    ('OP-2026-009', 'PRD-001', 200, 'en_proceso',  '2026-11-05 08:00', '2026-12-15', NULL),  -- todos los tipos completados
    ('OP-2026-010', 'PRD-003',  50, 'planificada', '2026-11-25 08:00', '2026-12-05', NULL)   -- planificada vencida
) AS v (codigo, producto, cantidad, estado, creacion, prevista, real)
JOIN productos p ON p.codigo = v.producto;

-- ---------------------------------------------------------------------
-- Operaciones
-- ---------------------------------------------------------------------
INSERT INTO operaciones (orden_id, tipo_operacion_id, area_id, operario_id, maquina_id, fecha_inicio, fecha_finalizacion, estado)
SELECT o.id, t.id, a.id, op.id, m.id, v.inicio::timestamptz, v.fin::timestamptz, v.estado
FROM (VALUES
    -- OP-2026-001 (finalizada)
    ('OP-2026-001', 'Corte',      'Corte',         '1001', 'CRT-01', '2026-09-02 08:00', '2026-09-03 16:00', 'completada'),
    ('OP-2026-001', 'Confección', 'Confección',    '1003', 'CNF-01', '2026-09-04 08:00', '2026-09-10 17:00', 'completada'),
    ('OP-2026-001', 'Acabado',    'Acabado',       '1006', 'ACB-01', '2026-09-11 08:00', '2026-09-14 12:00', 'completada'),
    ('OP-2026-001', 'Empaque',    'Empaque',       '1007', NULL,     '2026-09-15 08:00', '2026-09-16 15:00', 'completada'),
    -- OP-2026-002 (finalizada)
    ('OP-2026-002', 'Corte',      'Corte',         '1002', 'CRT-01', '2026-09-11 08:00', '2026-09-12 17:00', 'completada'),
    ('OP-2026-002', 'Confección', 'Confección',    '1004', 'CNF-02', '2026-09-13 08:00', '2026-09-25 17:00', 'completada'),
    ('OP-2026-002', 'Acabado',    'Acabado',       '1006', NULL,     '2026-09-26 08:00', '2026-09-29 12:00', 'completada'),
    ('OP-2026-002', 'Empaque',    'Empaque',       '1007', NULL,     '2026-09-30 08:00', '2026-10-01 15:00', 'completada'),
    -- OP-2026-003 (en proceso, acabado pendiente)
    ('OP-2026-003', 'Corte',      'Corte',         '1001', 'CRT-01', '2026-10-16 08:00', '2026-10-17 16:00', 'completada'),
    ('OP-2026-003', 'Confección', 'Confección',    '1003', 'CNF-01', '2026-10-20 08:00', '2026-11-05 17:00', 'completada'),
    ('OP-2026-003', 'Acabado',    'Acabado',       '1006', 'ACB-01', NULL,               NULL,               'pendiente'),
    -- OP-2026-004 (en proceso, operación sin máquina)
    ('OP-2026-004', 'Corte',      'Corte',         '1002', 'CRT-01', '2026-11-02 08:00', '2026-11-04 17:00', 'completada'),
    ('OP-2026-004', 'Confección', 'Confección',    '1004', NULL,     '2026-11-06 08:00', NULL,               'en_proceso'),
    ('OP-2026-004', 'Confección', 'Confección',    '1003', 'CNF-02', '2026-11-10 08:00', NULL,               'en_proceso'),
    -- OP-2026-007 (cancelada)
    ('OP-2026-007', 'Corte',      'Corte',         '1001', 'CRT-01', '2026-10-02 08:00', NULL,               'cancelada'),
    -- OP-2026-009 (línea modular: un operario completa todos los tipos)
    ('OP-2026-009', 'Corte',      'Línea modular', '1010', 'MOD-01', '2026-11-06 08:00', '2026-11-07 17:00', 'completada'),
    ('OP-2026-009', 'Confección', 'Línea modular', '1010', 'MOD-01', '2026-11-08 08:00', '2026-11-20 17:00', 'completada'),
    ('OP-2026-009', 'Acabado',    'Línea modular', '1010', 'MOD-01', '2026-11-21 08:00', '2026-11-24 17:00', 'completada'),
    ('OP-2026-009', 'Empaque',    'Línea modular', '1010', NULL,     '2026-11-25 08:00', '2026-11-26 12:00', 'completada')
) AS v (orden, tipo, area, operario, maquina, inicio, fin, estado)
JOIN ordenes_produccion o ON o.codigo = v.orden
JOIN tipos_operacion   t  ON t.nombre = v.tipo
JOIN areas             a  ON a.nombre = v.area
JOIN operarios         op ON op.documento = v.operario
LEFT JOIN maquinas     m  ON m.codigo = v.maquina;

-- ---------------------------------------------------------------------
-- Entradas de inventario (solo proveedores activos y asociados)
-- ---------------------------------------------------------------------
INSERT INTO entradas_inventario (material_id, proveedor_id, cantidad, fecha_entrada, observacion)
SELECT m.id, p.id, v.cantidad, v.fecha::timestamptz, v.obs
FROM (VALUES
    ('MAT-001', '900123456-1',  500.000, '2026-08-20 09:00', 'Rollo inicial'),
    ('MAT-001', '900123456-1',  300.000, '2026-11-01 09:00', NULL),
    ('MAT-002', '900123456-1',  200.000, '2026-09-05 10:00', NULL),
    ('MAT-003', '456789',       300.000, '2026-10-25 11:00', 'Importación'),
    ('MAT-004', '800987654-3',   25.000, '2026-08-20 14:00', NULL),
    ('MAT-004', '901456789-0',   15.000, '2026-08-22 14:00', NULL),
    ('MAT-005', '800987654-3',   30.000, '2026-09-05 14:00', NULL),
    ('MAT-006', '800987654-3', 1500.000, '2026-09-05 15:00', NULL),
    ('MAT-006', '1098765432',   500.000, '2026-09-06 09:00', 'Compra a persona natural'),
    ('MAT-007', '800987654-3',  300.000, '2026-09-05 15:30', NULL),
    ('MAT-008', '901456789-0', 1000.000, '2026-08-25 10:00', NULL),
    ('MAT-009', '860555444-2',  500.000, '2026-08-25 11:00', NULL)
) AS v (material, proveedor, cantidad, fecha, obs)
JOIN materiales  m ON m.codigo = v.material
JOIN proveedores p ON p.numero_identificacion = v.proveedor;

-- ---------------------------------------------------------------------
-- Consumos de material (registrados mientras la orden estaba en proceso)
-- ---------------------------------------------------------------------
INSERT INTO consumos_material (orden_id, material_id, cantidad, fecha_consumo, observacion)
SELECT o.id, m.id, v.cantidad, v.fecha::timestamptz, v.obs
FROM (VALUES
    ('OP-2026-001', 'MAT-001', 150.000, '2026-09-02 09:00', 'Tendido y corte'),
    ('OP-2026-001', 'MAT-004',   8.000, '2026-09-04 09:00', NULL),
    ('OP-2026-001', 'MAT-008', 100.000, '2026-09-10 09:00', NULL),
    ('OP-2026-001', 'MAT-009', 100.000, '2026-09-15 09:00', NULL),
    ('OP-2026-002', 'MAT-002', 110.000, '2026-09-11 09:00', NULL),
    ('OP-2026-002', 'MAT-005',   5.000, '2026-09-13 09:00', NULL),
    ('OP-2026-002', 'MAT-006',  50.000, '2026-09-14 09:00', NULL),
    ('OP-2026-002', 'MAT-007',  50.000, '2026-09-14 09:30', NULL),
    ('OP-2026-002', 'MAT-008',  50.000, '2026-09-26 09:00', NULL),
    ('OP-2026-002', 'MAT-009',  50.000, '2026-09-30 09:00', NULL),
    ('OP-2026-003', 'MAT-001', 120.000, '2026-10-16 09:00', NULL),
    ('OP-2026-003', 'MAT-005',   6.000, '2026-10-20 09:00', NULL),
    ('OP-2026-003', 'MAT-006', 240.000, '2026-10-22 09:00', 'Tres botones por polo'),
    ('OP-2026-004', 'MAT-003', 180.000, '2026-11-02 09:00', NULL),
    ('OP-2026-004', 'MAT-004',  10.000, '2026-11-06 09:00', NULL),
    ('OP-2026-008', 'MAT-002',  20.000, '2026-10-21 09:00', 'Consumo previo a la cancelación'),
    ('OP-2026-009', 'MAT-001', 280.000, '2026-11-06 09:00', NULL),
    ('OP-2026-009', 'MAT-004',  15.000, '2026-11-08 09:00', NULL),
    ('OP-2026-009', 'MAT-008', 200.000, '2026-11-25 09:00', NULL),
    ('OP-2026-009', 'MAT-009', 120.000, '2026-11-25 09:30', NULL)
) AS v (orden, material, cantidad, fecha, obs)
JOIN ordenes_produccion o ON o.codigo = v.orden
JOIN materiales         m ON m.codigo = v.material;

-- Saldo derivado: existencia_actual = entradas - consumos (saldo inicial 0).
-- En operación normal esto lo hará la ruta de escritura protegida
-- (procedimientos 5.7 / 5.8 o trigger 7.15); aquí se calcula una sola vez.
UPDATE materiales m
SET existencia_actual =
      COALESCE((SELECT SUM(e.cantidad) FROM entradas_inventario e WHERE e.material_id = m.id), 0)
    - COALESCE((SELECT SUM(c.cantidad) FROM consumos_material  c WHERE c.material_id = m.id), 0);

-- ---------------------------------------------------------------------
-- Inspecciones de calidad (inspectores del área Calidad)
-- ---------------------------------------------------------------------
INSERT INTO inspecciones_calidad (orden_id, inspector_id, fecha_inspeccion, unidades_inspeccionadas, unidades_aprobadas, unidades_rechazadas, observacion)
SELECT o.id, op.id, v.fecha::timestamptz, v.insp, v.apr, v.rech, v.obs
FROM (VALUES
    ('OP-2026-001', '1008', '2026-09-16 10:00', 60, 57,  3, 'Lote 1'),
    ('OP-2026-001', '1009', '2026-09-17 10:00', 40, 39,  1, 'Lote 2'),
    ('OP-2026-002', '1008', '2026-10-02 10:00', 30, 25,  5, 'Defectos en costura lateral'),
    ('OP-2026-002', '1009', '2026-10-03 10:00', 20, 15,  5, 'Cierres desalineados'),
    ('OP-2026-003', '1009', '2026-11-06 10:00', 30, 29,  1, 'Inspección parcial'),
    ('OP-2026-009', '1008', '2026-11-27 09:00', 60, 55,  5, 'Lote 1'),
    ('OP-2026-009', '1008', '2026-12-02 09:00', 30, 28,  2, 'Lote 2A'),
    ('OP-2026-009', '1009', '2026-12-02 09:00', 30, 27,  3, 'Lote 2B (empate de fecha con 2A)')
) AS v (orden, inspector, fecha, insp, apr, rech, obs)
JOIN ordenes_produccion o  ON o.codigo = v.orden
JOIN operarios          op ON op.documento = v.inspector;

COMMIT;
