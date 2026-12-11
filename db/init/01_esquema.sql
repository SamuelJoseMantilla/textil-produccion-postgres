-- =====================================================================
--  Sistema de Producción Textil - Esquema físico (PostgreSQL 17)
--  Archivo: 01_esquema.sql
--  Se ejecuta automáticamente la PRIMERA vez que se crea el contenedor.
--
--  Decisiones de normalización (ver docs/diccionario-datos.md):
--   * Los estados se modelan como tablas catálogo con clave natural
--     (codigo). Así los valores válidos viven en datos, no en CHECKs
--     repetidos, y las consultas siguen usando WHERE estado = 'activo'.
--   * Tipos de identificación, departamentos, ciudades, tallas, colores
--     y categorías de material se separan en catálogos (3FN).
--   * La regla "el proveedor de una entrada debe estar asociado al
--     material" se garantiza con una FK compuesta hacia proveedor_material.
-- =====================================================================

SET client_encoding = 'UTF8';
SET timezone = 'America/Bogota';

-- ---------------------------------------------------------------------
-- 1. CATÁLOGOS DE ESTADO
-- ---------------------------------------------------------------------
CREATE TABLE estados_registro (
    codigo      VARCHAR(20)  PRIMARY KEY,
    descripcion VARCHAR(100) NOT NULL
);
COMMENT ON TABLE estados_registro IS 'Estados activo/inactivo para proveedores, materiales, categorías, productos, áreas y operarios.';

CREATE TABLE estados_maquina (
    codigo      VARCHAR(20)  PRIMARY KEY,
    descripcion VARCHAR(100) NOT NULL
);

CREATE TABLE estados_orden (
    codigo      VARCHAR(20)  PRIMARY KEY,
    descripcion VARCHAR(100) NOT NULL,
    es_final    BOOLEAN      NOT NULL DEFAULT FALSE
);
COMMENT ON COLUMN estados_orden.es_final IS 'TRUE para estados que no se pueden reabrir (finalizada, cancelada).';

CREATE TABLE transiciones_estado_orden (
    estado_origen  VARCHAR(20) NOT NULL REFERENCES estados_orden (codigo),
    estado_destino VARCHAR(20) NOT NULL REFERENCES estados_orden (codigo),
    CONSTRAINT pk_transiciones_estado_orden PRIMARY KEY (estado_origen, estado_destino),
    CONSTRAINT ck_transicion_distinta CHECK (estado_origen <> estado_destino)
);
COMMENT ON TABLE transiciones_estado_orden IS 'Transiciones de estado permitidas para una orden (regla de negocio 3 y 9). Útil para el trigger del ejercicio 7.10.';

CREATE TABLE estados_operacion (
    codigo      VARCHAR(20)  PRIMARY KEY,
    descripcion VARCHAR(100) NOT NULL
);

-- ---------------------------------------------------------------------
-- 2. CATÁLOGOS GENERALES
-- ---------------------------------------------------------------------
CREATE TABLE tipos_identificacion (
    id     SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    codigo VARCHAR(10)  NOT NULL CONSTRAINT uq_tipos_identificacion_codigo UNIQUE,
    nombre VARCHAR(60)  NOT NULL CONSTRAINT uq_tipos_identificacion_nombre UNIQUE
);

CREATE TABLE departamentos (
    id     SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre VARCHAR(80) NOT NULL CONSTRAINT uq_departamentos_nombre UNIQUE
);

CREATE TABLE ciudades (
    id              INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    departamento_id SMALLINT    NOT NULL REFERENCES departamentos (id),
    nombre          VARCHAR(80) NOT NULL,
    CONSTRAINT uq_ciudades_departamento_nombre UNIQUE (departamento_id, nombre)
);

CREATE TABLE unidades_medida (
    id      SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre  VARCHAR(40) NOT NULL CONSTRAINT uq_unidades_medida_nombre  UNIQUE,
    simbolo VARCHAR(10) NOT NULL CONSTRAINT uq_unidades_medida_simbolo UNIQUE
);

CREATE TABLE tallas (
    id                 SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    codigo             VARCHAR(10) NOT NULL CONSTRAINT uq_tallas_codigo UNIQUE,
    nombre             VARCHAR(40) NOT NULL,
    orden_presentacion SMALLINT    NOT NULL CONSTRAINT uq_tallas_orden UNIQUE
                                   CONSTRAINT ck_tallas_orden CHECK (orden_presentacion > 0)
);

CREATE TABLE colores (
    id         SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre     VARCHAR(40) NOT NULL CONSTRAINT uq_colores_nombre UNIQUE,
    codigo_hex CHAR(7)              CONSTRAINT ck_colores_hex CHECK (codigo_hex ~ '^#[0-9A-Fa-f]{6}$')
);

-- ---------------------------------------------------------------------
-- 3. PROVEEDORES Y MATERIALES
-- ---------------------------------------------------------------------
CREATE TABLE proveedores (
    id                     INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    tipo_identificacion_id SMALLINT     NOT NULL REFERENCES tipos_identificacion (id),
    numero_identificacion  VARCHAR(20)  NOT NULL,
    razon_social           VARCHAR(150) NOT NULL,
    correo                 VARCHAR(120),
    telefono               VARCHAR(20),
    ciudad_id              INTEGER      REFERENCES ciudades (id),
    estado                 VARCHAR(20)  NOT NULL DEFAULT 'activo' REFERENCES estados_registro (codigo),
    fecha_registro         TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at             TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT uq_proveedores_identificacion UNIQUE (tipo_identificacion_id, numero_identificacion),
    CONSTRAINT ck_proveedores_correo CHECK (correo IS NULL OR correo ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
    CONSTRAINT ck_proveedores_numero CHECK (btrim(numero_identificacion) <> '')
);

CREATE TABLE categorias_material (
    id     SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre VARCHAR(60) NOT NULL CONSTRAINT uq_categorias_material_nombre UNIQUE,
    estado VARCHAR(20) NOT NULL DEFAULT 'activo' REFERENCES estados_registro (codigo)
);
COMMENT ON TABLE categorias_material IS 'Tabla adicional: clasifica insumos (telas, hilos, botones...).';

CREATE TABLE materiales (
    id                    INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    codigo                VARCHAR(20)    NOT NULL CONSTRAINT uq_materiales_codigo UNIQUE,
    nombre                VARCHAR(120)   NOT NULL,
    categoria_material_id SMALLINT       NOT NULL REFERENCES categorias_material (id),
    unidad_medida_id      SMALLINT       NOT NULL REFERENCES unidades_medida (id),
    existencia_actual     NUMERIC(14, 3) NOT NULL DEFAULT 0,
    existencia_minima     NUMERIC(14, 3) NOT NULL DEFAULT 0,
    estado                VARCHAR(20)    NOT NULL DEFAULT 'activo' REFERENCES estados_registro (codigo),
    fecha_registro        TIMESTAMPTZ    NOT NULL DEFAULT now(),
    updated_at            TIMESTAMPTZ    NOT NULL DEFAULT now(),
    CONSTRAINT ck_materiales_existencia_no_negativa CHECK (existencia_actual >= 0),
    CONSTRAINT ck_materiales_minimo_no_negativo     CHECK (existencia_minima >= 0)
);
COMMENT ON COLUMN materiales.existencia_actual IS 'Saldo derivado: SUM(entradas) - SUM(consumos). Saldo inicial 0. Nunca negativo.';
COMMENT ON COLUMN materiales.updated_at IS 'Campo requerido por el trigger del ejercicio 7.1.';

CREATE TABLE proveedor_material (
    proveedor_id     INTEGER     NOT NULL REFERENCES proveedores (id),
    material_id      INTEGER     NOT NULL REFERENCES materiales (id),
    fecha_asociacion TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT pk_proveedor_material PRIMARY KEY (proveedor_id, material_id)
);

-- ---------------------------------------------------------------------
-- 4. PRODUCTOS
-- ---------------------------------------------------------------------
CREATE TABLE categorias_producto (
    id     SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre VARCHAR(60) NOT NULL CONSTRAINT uq_categorias_producto_nombre UNIQUE,
    estado VARCHAR(20) NOT NULL DEFAULT 'activo' REFERENCES estados_registro (codigo)
);

CREATE TABLE productos (
    id             INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    codigo         VARCHAR(20)  NOT NULL CONSTRAINT uq_productos_codigo UNIQUE,
    nombre         VARCHAR(120) NOT NULL,
    categoria_id   SMALLINT     NOT NULL REFERENCES categorias_producto (id),
    descripcion    TEXT,
    talla_id       SMALLINT     NOT NULL REFERENCES tallas (id),
    color_id       SMALLINT     NOT NULL REFERENCES colores (id),
    estado         VARCHAR(20)  NOT NULL DEFAULT 'activo' REFERENCES estados_registro (codigo),
    fecha_registro TIMESTAMPTZ  NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------------
-- 5. ÁREAS, OPERARIOS Y MÁQUINAS
-- ---------------------------------------------------------------------
CREATE TABLE areas (
    id     SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre VARCHAR(60) NOT NULL CONSTRAINT uq_areas_nombre UNIQUE,
    estado VARCHAR(20) NOT NULL DEFAULT 'activo' REFERENCES estados_registro (codigo)
);

CREATE TABLE operarios (
    id                     INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    tipo_identificacion_id SMALLINT     NOT NULL REFERENCES tipos_identificacion (id),
    documento              VARCHAR(20)  NOT NULL CONSTRAINT uq_operarios_documento UNIQUE,
    nombres                VARCHAR(80)  NOT NULL,
    apellidos              VARCHAR(80)  NOT NULL,
    correo                 VARCHAR(120) CONSTRAINT uq_operarios_correo UNIQUE,
    area_id                SMALLINT     NOT NULL REFERENCES areas (id),
    fecha_vinculacion      DATE         NOT NULL,
    estado                 VARCHAR(20)  NOT NULL DEFAULT 'activo' REFERENCES estados_registro (codigo),
    CONSTRAINT ck_operarios_correo CHECK (correo IS NULL OR correo ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$')
);

CREATE TABLE maquinas (
    id             INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    codigo         VARCHAR(20)  NOT NULL CONSTRAINT uq_maquinas_codigo UNIQUE,
    nombre         VARCHAR(100) NOT NULL,
    area_id        SMALLINT     NOT NULL REFERENCES areas (id),
    estado         VARCHAR(20)  NOT NULL DEFAULT 'disponible' REFERENCES estados_maquina (codigo),
    fecha_registro TIMESTAMPTZ  NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------------
-- 6. ÓRDENES Y OPERACIONES
-- ---------------------------------------------------------------------
CREATE TABLE ordenes_produccion (
    id                      INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    codigo                  VARCHAR(20) NOT NULL CONSTRAINT uq_ordenes_codigo UNIQUE,
    producto_id             INTEGER     NOT NULL REFERENCES productos (id) ON DELETE RESTRICT,
    cantidad_planificada    INTEGER     NOT NULL,
    estado                  VARCHAR(20) NOT NULL DEFAULT 'planificada' REFERENCES estados_orden (codigo),
    fecha_creacion          TIMESTAMPTZ NOT NULL DEFAULT now(),
    fecha_prevista          DATE        NOT NULL,
    fecha_real_finalizacion TIMESTAMPTZ,
    CONSTRAINT ck_ordenes_cantidad CHECK (cantidad_planificada > 0),
    -- Solo las órdenes finalizadas tienen fecha real (reglas 8 y 9)
    CONSTRAINT ck_ordenes_fecha_real CHECK (
        (estado = 'finalizada' AND fecha_real_finalizacion IS NOT NULL)
        OR (estado <> 'finalizada' AND fecha_real_finalizacion IS NULL)
    ),
    CONSTRAINT ck_ordenes_fecha_real_posterior CHECK (
        fecha_real_finalizacion IS NULL OR fecha_real_finalizacion >= fecha_creacion
    )
);

CREATE TABLE tipos_operacion (
    id                 SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre             VARCHAR(40) NOT NULL CONSTRAINT uq_tipos_operacion_nombre UNIQUE,
    orden_presentacion SMALLINT    NOT NULL CONSTRAINT uq_tipos_operacion_orden UNIQUE
                                   CONSTRAINT ck_tipos_operacion_orden CHECK (orden_presentacion > 0)
);

CREATE TABLE operaciones (
    id                 INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    orden_id           INTEGER     NOT NULL REFERENCES ordenes_produccion (id),
    tipo_operacion_id  SMALLINT    NOT NULL REFERENCES tipos_operacion (id),
    area_id            SMALLINT    NOT NULL REFERENCES areas (id),
    operario_id        INTEGER     NOT NULL REFERENCES operarios (id),
    maquina_id         INTEGER     REFERENCES maquinas (id),
    fecha_inicio       TIMESTAMPTZ,
    fecha_finalizacion TIMESTAMPTZ,
    estado             VARCHAR(20) NOT NULL DEFAULT 'pendiente' REFERENCES estados_operacion (codigo),
    CONSTRAINT ck_operaciones_fechas CHECK (
        fecha_finalizacion IS NULL OR fecha_inicio IS NULL OR fecha_finalizacion >= fecha_inicio
    ),
    -- Coherencia estado / fechas ("se registran cuando corresponda")
    CONSTRAINT ck_operaciones_estado_fechas CHECK (
        (estado = 'pendiente'  AND fecha_finalizacion IS NULL)
     OR (estado = 'en_proceso' AND fecha_inicio IS NOT NULL AND fecha_finalizacion IS NULL)
     OR (estado = 'completada' AND fecha_inicio IS NOT NULL AND fecha_finalizacion IS NOT NULL)
     OR (estado = 'cancelada')
    )
);
COMMENT ON COLUMN operaciones.maquina_id IS 'Opcional. Si se asigna debe estar disponible y pertenecer al área (validado por trigger 7.6).';

-- ---------------------------------------------------------------------
-- 7. MOVIMIENTOS DE INVENTARIO (inmutables)
-- ---------------------------------------------------------------------
CREATE TABLE entradas_inventario (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    material_id   INTEGER        NOT NULL REFERENCES materiales (id),
    proveedor_id  INTEGER        NOT NULL REFERENCES proveedores (id),
    cantidad      NUMERIC(14, 3) NOT NULL,
    fecha_entrada TIMESTAMPTZ    NOT NULL DEFAULT now(),
    observacion   TEXT,
    CONSTRAINT ck_entradas_cantidad_positiva CHECK (cantidad > 0),
    -- El proveedor debe estar previamente asociado al material (regla 5)
    CONSTRAINT fk_entradas_proveedor_material FOREIGN KEY (proveedor_id, material_id)
        REFERENCES proveedor_material (proveedor_id, material_id)
);

CREATE TABLE consumos_material (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    orden_id      INTEGER        NOT NULL REFERENCES ordenes_produccion (id),
    material_id   INTEGER        NOT NULL REFERENCES materiales (id),
    cantidad      NUMERIC(14, 3) NOT NULL,
    fecha_consumo TIMESTAMPTZ    NOT NULL DEFAULT now(),
    observacion   TEXT,
    CONSTRAINT ck_consumos_cantidad_positiva CHECK (cantidad > 0)
);

-- ---------------------------------------------------------------------
-- 8. CALIDAD
-- ---------------------------------------------------------------------
CREATE TABLE inspecciones_calidad (
    id                      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    orden_id                INTEGER     NOT NULL REFERENCES ordenes_produccion (id),
    inspector_id            INTEGER     NOT NULL REFERENCES operarios (id),
    fecha_inspeccion        TIMESTAMPTZ NOT NULL DEFAULT now(),
    unidades_inspeccionadas INTEGER     NOT NULL,
    unidades_aprobadas      INTEGER     NOT NULL,
    unidades_rechazadas     INTEGER     NOT NULL,
    observacion             TEXT,
    CONSTRAINT ck_inspecciones_positivas  CHECK (unidades_inspeccionadas > 0),
    CONSTRAINT ck_inspecciones_no_negativas CHECK (unidades_aprobadas >= 0 AND unidades_rechazadas >= 0),
    CONSTRAINT ck_inspecciones_suma CHECK (unidades_inspeccionadas = unidades_aprobadas + unidades_rechazadas)
);

-- ---------------------------------------------------------------------
-- 9. AUDITORÍA
-- ---------------------------------------------------------------------
CREATE TABLE auditoria (
    id             BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    tabla          VARCHAR(63) NOT NULL,
    operacion      VARCHAR(10) NOT NULL,
    registro_id    TEXT        NOT NULL,
    valor_anterior JSONB,
    valor_nuevo    JSONB,
    usuario        VARCHAR(63) NOT NULL DEFAULT current_user,
    fecha          TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT ck_auditoria_operacion CHECK (operacion IN ('INSERT', 'UPDATE', 'DELETE'))
);

-- ---------------------------------------------------------------------
-- 10. ÍNDICES SOBRE CLAVES FORÁNEAS Y FILTROS FRECUENTES
--     (PostgreSQL no indexa las FK automáticamente)
-- ---------------------------------------------------------------------
CREATE INDEX ix_ciudades_departamento       ON ciudades (departamento_id);
CREATE INDEX ix_proveedores_ciudad          ON proveedores (ciudad_id);
CREATE INDEX ix_materiales_unidad           ON materiales (unidad_medida_id);
CREATE INDEX ix_materiales_categoria        ON materiales (categoria_material_id);
CREATE INDEX ix_proveedor_material_material ON proveedor_material (material_id);
CREATE INDEX ix_productos_categoria         ON productos (categoria_id);
CREATE INDEX ix_operarios_area              ON operarios (area_id);
CREATE INDEX ix_maquinas_area               ON maquinas (area_id);
CREATE INDEX ix_ordenes_producto            ON ordenes_produccion (producto_id);
CREATE INDEX ix_ordenes_estado              ON ordenes_produccion (estado);
CREATE INDEX ix_ordenes_fecha_creacion      ON ordenes_produccion (fecha_creacion);
CREATE INDEX ix_operaciones_orden           ON operaciones (orden_id);
CREATE INDEX ix_operaciones_tipo            ON operaciones (tipo_operacion_id);
CREATE INDEX ix_operaciones_area_estado     ON operaciones (area_id, estado);
CREATE INDEX ix_operaciones_operario        ON operaciones (operario_id);
CREATE INDEX ix_operaciones_maquina         ON operaciones (maquina_id) WHERE maquina_id IS NOT NULL;
CREATE INDEX ix_entradas_material_fecha     ON entradas_inventario (material_id, fecha_entrada);
CREATE INDEX ix_entradas_proveedor          ON entradas_inventario (proveedor_id);
CREATE INDEX ix_consumos_orden              ON consumos_material (orden_id);
CREATE INDEX ix_consumos_material_fecha     ON consumos_material (material_id, fecha_consumo);
CREATE INDEX ix_inspecciones_orden_fecha    ON inspecciones_calidad (orden_id, fecha_inspeccion);
CREATE INDEX ix_inspecciones_inspector      ON inspecciones_calidad (inspector_id);
CREATE INDEX ix_auditoria_tabla_registro    ON auditoria (tabla, registro_id);

-- ---------------------------------------------------------------------
-- 11. VALORES DE LOS CATÁLOGOS DE ESTADO (parte del modelo, no de prueba)
-- ---------------------------------------------------------------------
INSERT INTO estados_registro (codigo, descripcion) VALUES
    ('activo',   'Registro habilitado para operar'),
    ('inactivo', 'Registro deshabilitado');

INSERT INTO estados_maquina (codigo, descripcion) VALUES
    ('disponible',       'Lista para asignarse a operaciones'),
    ('en_mantenimiento', 'Fuera de servicio temporalmente por mantenimiento'),
    ('inactiva',         'Dada de baja o fuera de uso');

INSERT INTO estados_orden (codigo, descripcion, es_final) VALUES
    ('planificada', 'Orden creada, aún sin iniciar',        FALSE),
    ('en_proceso',  'Orden en ejecución',                   FALSE),
    ('finalizada',  'Orden cerrada con inspección completa', TRUE),
    ('cancelada',   'Orden anulada',                        TRUE);

INSERT INTO transiciones_estado_orden (estado_origen, estado_destino) VALUES
    ('planificada', 'en_proceso'),
    ('planificada', 'cancelada'),
    ('en_proceso',  'finalizada'),
    ('en_proceso',  'cancelada');

INSERT INTO estados_operacion (codigo, descripcion) VALUES
    ('pendiente',  'Operación registrada, sin iniciar'),
    ('en_proceso', 'Operación en ejecución'),
    ('completada', 'Operación terminada'),
    ('cancelada',  'Operación anulada');
