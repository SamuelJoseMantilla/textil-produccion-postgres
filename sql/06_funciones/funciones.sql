-- =====================================================================
--  6. FUNCIONES ALMACENADAS (8)
--  Escalares (6.1 a 6.5 y 6.8): devuelven UN valor y se usan dentro de
--  SELECT, WHERE, etc.
--  Tabulares (6.6 y 6.7): RETURNS TABLE, se consultan con FROM como si
--  fueran una tabla.
--  Ejecutar ANTES de 07_triggers y 05_procedimientos (estos las usan).
-- =====================================================================

-- ---------------------------------------------------------------------
-- 6.1 Cantidad de operarios activos de un área
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_operarios_activos_area(p_area_id INTEGER)
RETURNS INTEGER
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_total INTEGER;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM areas WHERE id = p_area_id) THEN
        RAISE EXCEPTION 'El área % no existe', p_area_id
            USING ERRCODE = 'no_data_found';
    END IF;

    SELECT count(*)
      INTO v_total
      FROM operarios
     WHERE area_id = p_area_id
       AND estado  = 'activo';

    RETURN v_total;
END;
$$;

-- Prueba: SELECT nombre, fn_operarios_activos_area(id) FROM areas ORDER BY id;

-- ---------------------------------------------------------------------
-- 6.2 Existencia actual de un material
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_existencia_material(p_material_id INTEGER)
RETURNS NUMERIC
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_existencia NUMERIC(14, 3);
BEGIN
    SELECT existencia_actual
      INTO v_existencia
      FROM materiales
     WHERE id = p_material_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El material % no existe', p_material_id
            USING ERRCODE = 'no_data_found';
    END IF;

    RETURN v_existencia;
END;
$$;

-- Prueba: SELECT codigo, fn_existencia_material(id) FROM materiales ORDER BY codigo;

-- ---------------------------------------------------------------------
-- 6.3 ¿El material tiene existencia menor o igual a su mínimo?
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_material_existencia_baja(p_material_id INTEGER)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_baja BOOLEAN;
BEGIN
    SELECT existencia_actual <= existencia_minima
      INTO v_baja
      FROM materiales
     WHERE id = p_material_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El material % no existe', p_material_id
            USING ERRCODE = 'no_data_found';
    END IF;

    RETURN v_baja;
END;
$$;

-- Prueba: SELECT codigo, existencia_actual, existencia_minima,
--                fn_material_existencia_baja(id) FROM materiales ORDER BY codigo;

-- ---------------------------------------------------------------------
-- 6.4 Nombre completo de un operario
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_nombre_completo_operario(p_operario_id INTEGER)
RETURNS TEXT
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_nombre TEXT;
BEGIN
    SELECT nombres || ' ' || apellidos
      INTO v_nombre
      FROM operarios
     WHERE id = p_operario_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El operario % no existe', p_operario_id
            USING ERRCODE = 'no_data_found';
    END IF;

    RETURN v_nombre;
END;
$$;

-- Prueba: SELECT id, fn_nombre_completo_operario(id) FROM operarios ORDER BY id;

-- ---------------------------------------------------------------------
-- 6.5 Tasa de aprobación de una orden (NULL si no hay inspecciones)
--     aprobadas / inspeccionadas * 100, redondeada a 2 decimales.
--     NULLIF evita la división por cero: si la suma es 0 o NULL el
--     resultado es NULL.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_tasa_aprobacion_orden(p_orden_id INTEGER)
RETURNS NUMERIC
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_tasa NUMERIC(5, 2);
BEGIN
    IF NOT EXISTS (SELECT 1 FROM ordenes_produccion WHERE id = p_orden_id) THEN
        RAISE EXCEPTION 'La orden % no existe', p_orden_id
            USING ERRCODE = 'no_data_found';
    END IF;

    SELECT round(sum(unidades_aprobadas) * 100.0
                 / NULLIF(sum(unidades_inspeccionadas), 0), 2)
      INTO v_tasa
      FROM inspecciones_calidad
     WHERE orden_id = p_orden_id;

    RETURN v_tasa;   -- NULL cuando no hay inspecciones
END;
$$;

-- Prueba: SELECT codigo, fn_tasa_aprobacion_orden(id) FROM ordenes_produccion ORDER BY codigo;

-- ---------------------------------------------------------------------
-- 6.6 (TABULAR) Órdenes en proceso de un producto con cantidad
--     planificada y avance de inspección (0 si no hay inspecciones).
--     La suma se calcula en una subconsulta agrupada para no duplicar.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_ordenes_en_proceso_producto(p_producto_id INTEGER)
RETURNS TABLE (
    orden_id                INTEGER,
    codigo_orden            VARCHAR,
    cantidad_planificada    INTEGER,
    unidades_inspeccionadas BIGINT,
    avance_inspeccion       NUMERIC
)
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM productos WHERE id = p_producto_id) THEN
        RAISE EXCEPTION 'El producto % no existe', p_producto_id
            USING ERRCODE = 'no_data_found';
    END IF;

    RETURN QUERY
    SELECT o.id,
           o.codigo,
           o.cantidad_planificada,
           COALESCE(i.total, 0)::BIGINT,
           round(COALESCE(i.total, 0) * 100.0 / o.cantidad_planificada, 2)
      FROM ordenes_produccion o
      LEFT JOIN (SELECT ic.orden_id, sum(ic.unidades_inspeccionadas) AS total
                   FROM inspecciones_calidad ic
                  GROUP BY ic.orden_id) i ON i.orden_id = o.id
     WHERE o.producto_id = p_producto_id
       AND o.estado      = 'en_proceso'
     ORDER BY o.codigo;
END;
$$;

-- Prueba: SELECT * FROM fn_ordenes_en_proceso_producto(2);

-- ---------------------------------------------------------------------
-- 6.7 (TABULAR) Materiales consumidos en una orden: total y unidad.
--     Se agrupa por material, así nunca se suman unidades diferentes.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_materiales_consumidos_orden(p_orden_id INTEGER)
RETURNS TABLE (
    material_id     INTEGER,
    codigo_material VARCHAR,
    nombre_material VARCHAR,
    cantidad_total  NUMERIC,
    unidad          VARCHAR
)
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM ordenes_produccion WHERE id = p_orden_id) THEN
        RAISE EXCEPTION 'La orden % no existe', p_orden_id
            USING ERRCODE = 'no_data_found';
    END IF;

    RETURN QUERY
    SELECT m.id, m.codigo, m.nombre, sum(c.cantidad), u.simbolo
      FROM consumos_material c
      JOIN materiales m      ON m.id = c.material_id
      JOIN unidades_medida u ON u.id = m.unidad_medida_id
     WHERE c.orden_id = p_orden_id
     GROUP BY m.id, m.codigo, m.nombre, u.simbolo
     ORDER BY m.codigo;
END;
$$;

-- Prueba: SELECT * FROM fn_materiales_consumidos_orden(3);

-- ---------------------------------------------------------------------
-- 6.8 Clasificar una tasa de rechazo (umbrales del ejercicio avanzado 12)
--     baja < 5 ; media 5 a < 15 ; alta >= 15 ; NULL -> 'sin información'
--     IMMUTABLE: depende solo del parámetro (no lee tablas).
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_clasificar_tasa_rechazo(p_tasa NUMERIC)
RETURNS TEXT
LANGUAGE plpgsql
IMMUTABLE
AS $$
BEGIN
    IF p_tasa IS NULL THEN
        RETURN 'sin información';
    ELSIF p_tasa < 0 OR p_tasa > 100 THEN
        RAISE EXCEPTION 'Tasa fuera de rango (0-100): %', p_tasa
            USING ERRCODE = 'invalid_parameter_value';
    ELSIF p_tasa < 5 THEN
        RETURN 'baja';
    ELSIF p_tasa < 15 THEN
        RETURN 'media';
    ELSE
        RETURN 'alta';
    END IF;
END;
$$;

-- Prueba combinada (tasa de rechazo = 100 - aprobación cuando hay datos):
-- SELECT codigo,
--        100 - fn_tasa_aprobacion_orden(id)                             AS tasa_rechazo,
--        fn_clasificar_tasa_rechazo(100 - fn_tasa_aprobacion_orden(id)) AS clasificacion
-- FROM ordenes_produccion ORDER BY codigo;
