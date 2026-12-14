-- =====================================================================
--  5. PROCEDIMIENTOS ALMACENADOS (15)
--  Orden de ejecución de los archivos: 06_funciones -> 07_triggers ->
--  05_procedimientos (5.7 y 5.8 dependen de los triggers de saldo 7.15,
--  que son la ÚNICA vía que modifica materiales.existencia_actual).
--
--  Se invocan con CALL. Ejemplo: CALL sp_iniciar_orden(1);
--  Los IDs nuevos se devuelven en un parámetro INOUT (p_id) y también
--  se informan con RAISE NOTICE.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 5.1 Registrar un proveedor (sin duplicar tipo + número de identificación)
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_registrar_proveedor(
    p_tipo_identificacion  VARCHAR,          -- código: NIT, CC, CE, PAS
    p_numero               VARCHAR,
    p_razon_social         VARCHAR,
    p_correo               VARCHAR DEFAULT NULL,
    p_telefono             VARCHAR DEFAULT NULL,
    p_ciudad_id            INTEGER DEFAULT NULL,
    INOUT p_id             INTEGER DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_tipo_id SMALLINT;
BEGIN
    SELECT id INTO v_tipo_id
      FROM tipos_identificacion
     WHERE codigo = upper(btrim(p_tipo_identificacion));

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Tipo de identificación "%" no existe', p_tipo_identificacion;
    END IF;

    IF p_numero IS NULL OR btrim(p_numero) = '' THEN
        RAISE EXCEPTION 'El número de identificación es obligatorio';
    END IF;

    IF p_razon_social IS NULL OR btrim(p_razon_social) = '' THEN
        RAISE EXCEPTION 'La razón social es obligatoria';
    END IF;

    IF EXISTS (SELECT 1 FROM proveedores
                WHERE tipo_identificacion_id = v_tipo_id
                  AND numero_identificacion  = btrim(p_numero)) THEN
        RAISE EXCEPTION 'Ya existe un proveedor con % %', p_tipo_identificacion, p_numero;
    END IF;

    INSERT INTO proveedores (tipo_identificacion_id, numero_identificacion, razon_social,
                             correo, telefono, ciudad_id)
    VALUES (v_tipo_id, btrim(p_numero), btrim(p_razon_social),
            p_correo, p_telefono, p_ciudad_id)
    RETURNING id INTO p_id;

    RAISE NOTICE 'Proveedor registrado con id %', p_id;

EXCEPTION
    -- Dos sesiones pueden pasar el IF EXISTS a la vez; la restricción
    -- UNIQUE detiene a la segunda y aquí se traduce el mensaje.
    WHEN unique_violation THEN
        RAISE EXCEPTION 'Ya existe un proveedor con % % (registro concurrente)',
                        p_tipo_identificacion, p_numero
            USING ERRCODE = 'unique_violation';
END;
$$;

-- Prueba: CALL sp_registrar_proveedor('NIT', '900111222-3', 'Telas de Prueba S.A.S.', 'ventas@prueba.com');
--         CALL sp_registrar_proveedor('NIT', '900111222-3', 'Repetido');   -- error

-- ---------------------------------------------------------------------
-- 5.2 Registrar un material con saldo inicial cero y unidad existente
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_registrar_material(
    p_codigo                VARCHAR,
    p_nombre                VARCHAR,
    p_categoria_material_id INTEGER,
    p_unidad                VARCHAR,          -- nombre o símbolo: 'metro' o 'm'
    p_existencia_minima     NUMERIC DEFAULT 0,
    INOUT p_id              INTEGER DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_unidad_id SMALLINT;
BEGIN
    SELECT id INTO v_unidad_id
      FROM unidades_medida
     WHERE lower(simbolo) = lower(btrim(p_unidad))
        OR lower(nombre)  = lower(btrim(p_unidad));

    IF NOT FOUND THEN
        RAISE EXCEPTION 'La unidad de medida "%" no existe', p_unidad;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM categorias_material WHERE id = p_categoria_material_id) THEN
        RAISE EXCEPTION 'La categoría de material % no existe', p_categoria_material_id;
    END IF;

    IF p_existencia_minima IS NULL OR p_existencia_minima < 0 THEN
        RAISE EXCEPTION 'La existencia mínima no puede ser negativa';
    END IF;

    IF EXISTS (SELECT 1 FROM materiales WHERE codigo = upper(btrim(p_codigo))) THEN
        RAISE EXCEPTION 'Ya existe un material con código %', p_codigo;
    END IF;

    INSERT INTO materiales (codigo, nombre, categoria_material_id, unidad_medida_id,
                            existencia_actual, existencia_minima)
    VALUES (upper(btrim(p_codigo)), btrim(p_nombre), p_categoria_material_id, v_unidad_id,
            0, p_existencia_minima)           -- saldo inicial SIEMPRE cero
    RETURNING id INTO p_id;

    RAISE NOTICE 'Material % registrado con id % y existencia 0', upper(btrim(p_codigo)), p_id;
END;
$$;

-- Prueba: CALL sp_registrar_material('MAT-013', 'Cinta reflectiva 2 cm', 5, 'm', 30);

-- ---------------------------------------------------------------------
-- 5.3 Activar o inactivar un material
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_cambiar_estado_material(
    p_material_id INTEGER,
    p_estado      VARCHAR                     -- 'activo' o 'inactivo'
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado_actual VARCHAR(20);
BEGIN
    IF p_estado NOT IN ('activo', 'inactivo') THEN
        RAISE EXCEPTION 'Estado inválido "%": use activo o inactivo', p_estado;
    END IF;

    SELECT estado INTO v_estado_actual
      FROM materiales
     WHERE id = p_material_id
       FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El material % no existe', p_material_id;
    END IF;

    IF v_estado_actual = p_estado THEN
        RAISE NOTICE 'El material % ya está %; no se hizo ningún cambio', p_material_id, p_estado;
        RETURN;
    END IF;

    UPDATE materiales SET estado = p_estado WHERE id = p_material_id;
    RAISE NOTICE 'Material %: % -> %', p_material_id, v_estado_actual, p_estado;
END;
$$;

-- Prueba: CALL sp_cambiar_estado_material(6, 'activo');  CALL sp_cambiar_estado_material(6, 'inactivo');

-- ---------------------------------------------------------------------
-- 5.4 Asociar un proveedor activo a un material activo sin duplicados
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_asociar_proveedor_material(
    p_proveedor_id INTEGER,
    p_material_id  INTEGER
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado VARCHAR(20);
BEGIN
    SELECT estado INTO v_estado FROM proveedores WHERE id = p_proveedor_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El proveedor % no existe', p_proveedor_id;
    ELSIF v_estado <> 'activo' THEN
        RAISE EXCEPTION 'El proveedor % está inactivo', p_proveedor_id;
    END IF;

    SELECT estado INTO v_estado FROM materiales WHERE id = p_material_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El material % no existe', p_material_id;
    ELSIF v_estado <> 'activo' THEN
        RAISE EXCEPTION 'El material % está inactivo', p_material_id;
    END IF;

    -- ON CONFLICT DO NOTHING es atómico: aunque dos sesiones lo intenten
    -- a la vez, la PK (proveedor_id, material_id) deja una sola fila.
    INSERT INTO proveedor_material (proveedor_id, material_id)
    VALUES (p_proveedor_id, p_material_id)
    ON CONFLICT (proveedor_id, material_id) DO NOTHING;

    IF FOUND THEN
        RAISE NOTICE 'Proveedor % asociado al material %', p_proveedor_id, p_material_id;
    ELSE
        RAISE EXCEPTION 'El proveedor % ya estaba asociado al material %', p_proveedor_id, p_material_id
            USING ERRCODE = 'unique_violation';
    END IF;
END;
$$;

-- Prueba: CALL sp_asociar_proveedor_material(1, 5);   -- MAT-011 no tenía proveedor
--         CALL sp_asociar_proveedor_material(1, 5);   -- error: duplicado

-- ---------------------------------------------------------------------
-- 5.5 Crear una orden planificada con producto activo y cantidad válida
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_crear_orden(
    p_codigo         VARCHAR,
    p_producto_id    INTEGER,
    p_cantidad       INTEGER,
    p_fecha_prevista DATE,
    INOUT p_id       INTEGER DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado_producto VARCHAR(20);
BEGIN
    SELECT estado INTO v_estado_producto FROM productos WHERE id = p_producto_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El producto % no existe', p_producto_id;
    ELSIF v_estado_producto <> 'activo' THEN
        RAISE EXCEPTION 'El producto % está inactivo', p_producto_id;
    END IF;

    IF p_cantidad IS NULL OR p_cantidad <= 0 THEN
        RAISE EXCEPTION 'La cantidad planificada debe ser un entero mayor que cero';
    END IF;

    IF p_fecha_prevista IS NULL OR p_fecha_prevista < current_date THEN
        RAISE EXCEPTION 'La fecha prevista es obligatoria y no puede estar en el pasado';
    END IF;

    IF EXISTS (SELECT 1 FROM ordenes_produccion WHERE codigo = upper(btrim(p_codigo))) THEN
        RAISE EXCEPTION 'Ya existe una orden con código %', p_codigo;
    END IF;

    INSERT INTO ordenes_produccion (codigo, producto_id, cantidad_planificada, estado, fecha_prevista)
    VALUES (upper(btrim(p_codigo)), p_producto_id, p_cantidad, 'planificada', p_fecha_prevista)
    RETURNING id INTO p_id;

    RAISE NOTICE 'Orden % creada (id %) en estado planificada', upper(btrim(p_codigo)), p_id;
END;
$$;

-- Prueba: CALL sp_crear_orden('OP-2026-011', 1, 75, current_date + 20);
--         CALL sp_crear_orden('OP-2026-012', 4, 10, current_date + 20);  -- error: PRD-007 inactivo

-- ---------------------------------------------------------------------
-- 5.6 Iniciar una orden planificada (planificada -> en_proceso)
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_iniciar_orden(p_orden_id INTEGER)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado VARCHAR(20);
BEGIN
    SELECT estado INTO v_estado
      FROM ordenes_produccion
     WHERE id = p_orden_id
       FOR UPDATE;                            -- nadie más la cambia mientras tanto

    IF NOT FOUND THEN
        RAISE EXCEPTION 'La orden % no existe', p_orden_id;
    ELSIF v_estado <> 'planificada' THEN
        RAISE EXCEPTION 'Solo se inician órdenes planificadas; la orden % está %', p_orden_id, v_estado;
    END IF;

    UPDATE ordenes_produccion SET estado = 'en_proceso' WHERE id = p_orden_id;
    RAISE NOTICE 'Orden % iniciada (en_proceso)', p_orden_id;
END;
$$;

-- Prueba: CALL sp_iniciar_orden(1);   -- OP-2026-006

-- ---------------------------------------------------------------------
-- 5.7 Registrar una entrada de inventario.
--     El saldo lo suma el trigger tg_entradas_sumar_saldo (7.15) dentro
--     de la misma transacción del INSERT => atómico y sin doble efecto.
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_registrar_entrada(
    p_material_id  INTEGER,
    p_proveedor_id INTEGER,
    p_cantidad     NUMERIC,
    p_observacion  TEXT DEFAULT NULL,
    INOUT p_id     BIGINT DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado VARCHAR(20);
    v_saldo  NUMERIC(14, 3);
BEGIN
    IF p_cantidad IS NULL OR p_cantidad <= 0 THEN
        RAISE EXCEPTION 'La cantidad debe ser mayor que cero';
    END IF;

    SELECT estado INTO v_estado FROM materiales WHERE id = p_material_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El material % no existe', p_material_id;
    ELSIF v_estado <> 'activo' THEN
        RAISE EXCEPTION 'El material % está inactivo', p_material_id;
    END IF;

    SELECT estado INTO v_estado FROM proveedores WHERE id = p_proveedor_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El proveedor % no existe', p_proveedor_id;
    ELSIF v_estado <> 'activo' THEN
        RAISE EXCEPTION 'El proveedor % está inactivo', p_proveedor_id;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM proveedor_material
                    WHERE proveedor_id = p_proveedor_id
                      AND material_id  = p_material_id) THEN
        RAISE EXCEPTION 'El proveedor % no está asociado al material %', p_proveedor_id, p_material_id;
    END IF;

    INSERT INTO entradas_inventario (material_id, proveedor_id, cantidad, observacion)
    VALUES (p_material_id, p_proveedor_id, p_cantidad, p_observacion)
    RETURNING id INTO p_id;                   -- aquí el trigger suma al saldo

    SELECT existencia_actual INTO v_saldo FROM materiales WHERE id = p_material_id;
    RAISE NOTICE 'Entrada % registrada. Nuevo saldo del material %: %', p_id, p_material_id, v_saldo;
END;
$$;

-- Prueba: CALL sp_registrar_entrada(11, 3, 15, 'Compra de hilo blanco');   -- MAT-004 pasa de 7 a 22

-- ---------------------------------------------------------------------
-- 5.8 Registrar un consumo de una orden en proceso sin existencias
--     negativas ante concurrencia.
--     El SELECT ... FOR UPDATE sobre el material serializa a las sesiones
--     que consumen el MISMO material: la segunda espera, y al continuar
--     lee el saldo ya actualizado por la primera. El trigger 7.15 vuelve
--     a verificar con el UPDATE condicional (defensa en profundidad).
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_registrar_consumo(
    p_orden_id    INTEGER,
    p_material_id INTEGER,
    p_cantidad    NUMERIC,
    p_observacion TEXT DEFAULT NULL,
    INOUT p_id    BIGINT DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado_orden VARCHAR(20);
    v_estado_mat   VARCHAR(20);
    v_existencia   NUMERIC(14, 3);
BEGIN
    IF p_cantidad IS NULL OR p_cantidad <= 0 THEN
        RAISE EXCEPTION 'La cantidad debe ser mayor que cero';
    END IF;

    SELECT estado INTO v_estado_orden
      FROM ordenes_produccion
     WHERE id = p_orden_id
       FOR SHARE;                              -- la orden no puede cerrarse mientras tanto
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La orden % no existe', p_orden_id;
    ELSIF v_estado_orden <> 'en_proceso' THEN
        RAISE EXCEPTION 'La orden % está %; solo se consumen materiales en órdenes en proceso',
                        p_orden_id, v_estado_orden;
    END IF;

    SELECT estado, existencia_actual INTO v_estado_mat, v_existencia
      FROM materiales
     WHERE id = p_material_id
       FOR UPDATE;                             -- bloqueo de la fila del material
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El material % no existe', p_material_id;
    ELSIF v_estado_mat <> 'activo' THEN
        RAISE EXCEPTION 'El material % está inactivo', p_material_id;
    ELSIF v_existencia < p_cantidad THEN
        RAISE EXCEPTION 'Existencia insuficiente del material %: disponible %, solicitado %',
                        p_material_id, v_existencia, p_cantidad;
    END IF;

    INSERT INTO consumos_material (orden_id, material_id, cantidad, observacion)
    VALUES (p_orden_id, p_material_id, p_cantidad, p_observacion)
    RETURNING id INTO p_id;                    -- aquí el trigger resta del saldo

    RAISE NOTICE 'Consumo % registrado. Saldo restante del material %: %',
                 p_id, p_material_id, v_existencia - p_cantidad;
END;
$$;

-- Prueba: CALL sp_registrar_consumo(10, 12, 4, 'Hilo negro para confección');
--         CALL sp_registrar_consumo(10, 12, 9999);    -- error: insuficiente

-- ---------------------------------------------------------------------
-- 5.9 Crear una operación de una orden en proceso (operario, área y
--     máquina opcional). p_iniciar = TRUE la deja en_proceso con fecha
--     de inicio; si no, queda pendiente.
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_crear_operacion(
    p_orden_id          INTEGER,
    p_tipo_operacion_id INTEGER,
    p_area_id           INTEGER,
    p_operario_id       INTEGER,
    p_maquina_id        INTEGER DEFAULT NULL,
    p_iniciar           BOOLEAN DEFAULT FALSE,
    INOUT p_id          INTEGER DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado VARCHAR(20);
    v_area   SMALLINT;
BEGIN
    SELECT estado INTO v_estado FROM ordenes_produccion WHERE id = p_orden_id FOR SHARE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La orden % no existe', p_orden_id;
    ELSIF v_estado <> 'en_proceso' THEN
        RAISE EXCEPTION 'La orden % está %; debe estar en proceso', p_orden_id, v_estado;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM tipos_operacion WHERE id = p_tipo_operacion_id) THEN
        RAISE EXCEPTION 'El tipo de operación % no existe', p_tipo_operacion_id;
    END IF;

    SELECT estado INTO v_estado FROM areas WHERE id = p_area_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El área % no existe', p_area_id;
    ELSIF v_estado <> 'activo' THEN
        RAISE EXCEPTION 'El área % está inactiva', p_area_id;
    END IF;

    SELECT estado, area_id INTO v_estado, v_area FROM operarios WHERE id = p_operario_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El operario % no existe', p_operario_id;
    ELSIF v_estado <> 'activo' THEN
        RAISE EXCEPTION 'El operario % está inactivo', p_operario_id;
    ELSIF v_area <> p_area_id THEN
        RAISE EXCEPTION 'El operario % no pertenece al área %', p_operario_id, p_area_id;
    END IF;

    IF p_maquina_id IS NOT NULL THEN
        SELECT estado, area_id INTO v_estado, v_area FROM maquinas WHERE id = p_maquina_id;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'La máquina % no existe', p_maquina_id;
        ELSIF v_estado <> 'disponible' THEN
            RAISE EXCEPTION 'La máquina % no está disponible (%)', p_maquina_id, v_estado;
        ELSIF v_area <> p_area_id THEN
            RAISE EXCEPTION 'La máquina % no pertenece al área %', p_maquina_id, p_area_id;
        END IF;
    END IF;

    INSERT INTO operaciones (orden_id, tipo_operacion_id, area_id, operario_id, maquina_id,
                             fecha_inicio, estado)
    VALUES (p_orden_id, p_tipo_operacion_id, p_area_id, p_operario_id, p_maquina_id,
            CASE WHEN p_iniciar THEN now() END,
            CASE WHEN p_iniciar THEN 'en_proceso' ELSE 'pendiente' END)
    RETURNING id INTO p_id;

    RAISE NOTICE 'Operación % creada en estado %', p_id,
                 CASE WHEN p_iniciar THEN 'en_proceso' ELSE 'pendiente' END;
END;
$$;

-- Prueba: CALL sp_crear_operacion(10, 3, 3, 6, NULL, TRUE);   -- acabado, sin máquina, iniciada
--         CALL sp_crear_operacion(10, 1, 1, 1, 1);            -- error: CRT-02 en mantenimiento

-- ---------------------------------------------------------------------
-- 5.10 Completar una operación en proceso.
--      La fecha de finalización la registra el trigger 7.11
--      (tg_operaciones_04_completar), que también valida fin >= inicio.
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_completar_operacion(p_operacion_id INTEGER)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado VARCHAR(20);
    v_fin    TIMESTAMPTZ;
BEGIN
    SELECT estado INTO v_estado FROM operaciones WHERE id = p_operacion_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La operación % no existe', p_operacion_id;
    ELSIF v_estado <> 'en_proceso' THEN
        RAISE EXCEPTION 'Solo se completan operaciones en proceso; la % está %', p_operacion_id, v_estado;
    END IF;

    UPDATE operaciones
       SET estado = 'completada'
     WHERE id = p_operacion_id
    RETURNING fecha_finalizacion INTO v_fin;

    RAISE NOTICE 'Operación % completada el %', p_operacion_id, v_fin;
END;
$$;

-- Prueba: CALL sp_completar_operacion(7);

-- ---------------------------------------------------------------------
-- 5.11 Mostrar con RAISE NOTICE planificada, inspeccionada y pendiente
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_resumen_inspeccion_orden(p_orden_id INTEGER)
LANGUAGE plpgsql
AS $$
DECLARE
    v_codigo         VARCHAR(20);
    v_planificada    INTEGER;
    v_inspeccionadas INTEGER;
BEGIN
    SELECT codigo, cantidad_planificada INTO v_codigo, v_planificada
      FROM ordenes_produccion
     WHERE id = p_orden_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'La orden % no existe', p_orden_id;
    END IF;

    SELECT COALESCE(sum(unidades_inspeccionadas), 0) INTO v_inspeccionadas
      FROM inspecciones_calidad
     WHERE orden_id = p_orden_id;

    RAISE NOTICE 'Orden %: planificada = %, inspeccionada = %, pendiente de inspección = %',
                 v_codigo, v_planificada, v_inspeccionadas, v_planificada - v_inspeccionadas;
END;
$$;

-- Prueba: CALL sp_resumen_inspeccion_orden(2);

-- ---------------------------------------------------------------------
-- 5.12 Registrar una inspección sin superar la cantidad planificada,
--      incluso con concurrencia: FOR UPDATE sobre la ORDEN hace que dos
--      inspecciones simultáneas de la misma orden se ejecuten una tras
--      otra; la segunda suma ya incluye la primera.
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_registrar_inspeccion(
    p_orden_id       INTEGER,
    p_inspector_id   INTEGER,
    p_inspeccionadas INTEGER,
    p_aprobadas      INTEGER,
    p_rechazadas     INTEGER,
    p_observacion    TEXT DEFAULT NULL,
    INOUT p_id       BIGINT DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado      VARCHAR(20);
    v_planificada INTEGER;
    v_acumulado   INTEGER;
BEGIN
    IF p_inspeccionadas IS NULL OR p_inspeccionadas <= 0 THEN
        RAISE EXCEPTION 'Las unidades inspeccionadas deben ser mayores que cero';
    END IF;
    IF p_aprobadas < 0 OR p_rechazadas < 0 THEN
        RAISE EXCEPTION 'Aprobadas y rechazadas no pueden ser negativas';
    END IF;
    IF p_inspeccionadas <> p_aprobadas + p_rechazadas THEN
        RAISE EXCEPTION 'Inspeccionadas (%) debe ser igual a aprobadas + rechazadas (%)',
                        p_inspeccionadas, p_aprobadas + p_rechazadas;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM operarios WHERE id = p_inspector_id AND estado = 'activo') THEN
        RAISE EXCEPTION 'El inspector % no existe o está inactivo', p_inspector_id;
    END IF;

    SELECT estado, cantidad_planificada INTO v_estado, v_planificada
      FROM ordenes_produccion
     WHERE id = p_orden_id
       FOR UPDATE;                             -- serializa las inspecciones de esta orden
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La orden % no existe', p_orden_id;
    ELSIF v_estado <> 'en_proceso' THEN
        RAISE EXCEPTION 'La orden % está %; solo se inspeccionan órdenes en proceso', p_orden_id, v_estado;
    END IF;

    SELECT COALESCE(sum(unidades_inspeccionadas), 0) INTO v_acumulado
      FROM inspecciones_calidad
     WHERE orden_id = p_orden_id;

    IF v_acumulado + p_inspeccionadas > v_planificada THEN
        RAISE EXCEPTION 'Se superaría la cantidad planificada: % ya inspeccionadas + % > %',
                        v_acumulado, p_inspeccionadas, v_planificada;
    END IF;

    INSERT INTO inspecciones_calidad (orden_id, inspector_id, unidades_inspeccionadas,
                                      unidades_aprobadas, unidades_rechazadas, observacion)
    VALUES (p_orden_id, p_inspector_id, p_inspeccionadas, p_aprobadas, p_rechazadas, p_observacion)
    RETURNING id INTO p_id;

    RAISE NOTICE 'Inspección % registrada. Inspeccionado: % de %',
                 p_id, v_acumulado + p_inspeccionadas, v_planificada;
END;
$$;

-- Prueba: CALL sp_registrar_inspeccion(2, 8, 50, 47, 3, 'Lote 3');
--         CALL sp_registrar_inspeccion(2, 8, 500, 500, 0);  -- error: supera lo planificado

-- ---------------------------------------------------------------------
-- 5.13 Calcular y mostrar tasa de aprobación y de rechazo de una orden
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_tasas_calidad_orden(p_orden_id INTEGER)
LANGUAGE plpgsql
AS $$
DECLARE
    v_codigo     VARCHAR(20);
    v_insp       INTEGER;
    v_aprob      INTEGER;
    v_rech       INTEGER;
BEGIN
    SELECT codigo INTO v_codigo FROM ordenes_produccion WHERE id = p_orden_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La orden % no existe', p_orden_id;
    END IF;

    SELECT sum(unidades_inspeccionadas), sum(unidades_aprobadas), sum(unidades_rechazadas)
      INTO v_insp, v_aprob, v_rech
      FROM inspecciones_calidad
     WHERE orden_id = p_orden_id;

    IF v_insp IS NULL THEN
        RAISE NOTICE 'Orden %: sin información (no tiene inspecciones)', v_codigo;
    ELSE
        RAISE NOTICE 'Orden %: aprobación % %% (% de %), rechazo % %% (% de %)',
                     v_codigo,
                     round(v_aprob * 100.0 / v_insp, 2), v_aprob, v_insp,
                     round(v_rech  * 100.0 / v_insp, 2), v_rech,  v_insp;
    END IF;
END;
$$;

-- Prueba: CALL sp_tasas_calidad_orden(5);  CALL sp_tasas_calidad_orden(10);

-- ---------------------------------------------------------------------
-- 5.14 Finalizar una orden en proceso (regla 8)
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_finalizar_orden(p_orden_id INTEGER)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado      VARCHAR(20);
    v_planificada INTEGER;
    v_inspeccion  INTEGER;
BEGIN
    SELECT estado, cantidad_planificada INTO v_estado, v_planificada
      FROM ordenes_produccion
     WHERE id = p_orden_id
       FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La orden % no existe', p_orden_id;
    ELSIF v_estado <> 'en_proceso' THEN
        RAISE EXCEPTION 'Solo se finalizan órdenes en proceso; la orden % está %', p_orden_id, v_estado;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM operaciones
                    WHERE orden_id = p_orden_id AND estado = 'completada') THEN
        RAISE EXCEPTION 'La orden % no tiene ninguna operación completada', p_orden_id;
    END IF;

    IF EXISTS (SELECT 1 FROM operaciones
                WHERE orden_id = p_orden_id AND estado IN ('pendiente', 'en_proceso')) THEN
        RAISE EXCEPTION 'La orden % tiene operaciones pendientes o en proceso', p_orden_id;
    END IF;

    SELECT COALESCE(sum(unidades_inspeccionadas), 0) INTO v_inspeccion
      FROM inspecciones_calidad
     WHERE orden_id = p_orden_id;

    IF v_inspeccion <> v_planificada THEN
        RAISE EXCEPTION 'Total inspeccionado (%) distinto de la cantidad planificada (%)',
                        v_inspeccion, v_planificada;
    END IF;

    UPDATE ordenes_produccion
       SET estado = 'finalizada',
           fecha_real_finalizacion = now()
     WHERE id = p_orden_id;

    RAISE NOTICE 'Orden % finalizada', p_orden_id;
END;
$$;

-- Prueba: CALL sp_finalizar_orden(2);  -- error: 120 de 200 inspeccionadas

-- ---------------------------------------------------------------------
-- 5.15 Asociación proveedor-material manejando duplicidad y FK sin
--      ocultar errores inesperados. A diferencia de 5.4, aquí se deja
--      actuar a las restricciones (PK y FK) y se capturan SOLO sus
--      SQLSTATE; cualquier otro error se propaga tal cual (no hay
--      WHEN OTHERS).
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_asociar_proveedor_material_seguro(
    p_proveedor_id INTEGER,
    p_material_id  INTEGER
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_restriccion TEXT;
BEGIN
    INSERT INTO proveedor_material (proveedor_id, material_id)
    VALUES (p_proveedor_id, p_material_id);

    RAISE NOTICE 'Asociación creada: proveedor % - material %', p_proveedor_id, p_material_id;

EXCEPTION
    WHEN unique_violation THEN               -- SQLSTATE 23505 (PK repetida)
        RAISE NOTICE 'La asociación proveedor % - material % ya existía; no se duplicó',
                     p_proveedor_id, p_material_id;

    WHEN foreign_key_violation THEN          -- SQLSTATE 23503
        GET STACKED DIAGNOSTICS v_restriccion = CONSTRAINT_NAME;
        RAISE EXCEPTION 'Proveedor % o material % no existe (restricción %)',
                        p_proveedor_id, p_material_id, v_restriccion
            USING ERRCODE = 'foreign_key_violation';
END;
$$;

-- Prueba: CALL sp_asociar_proveedor_material_seguro(2, 4);    -- ya existe -> NOTICE
--         CALL sp_asociar_proveedor_material_seguro(999, 4);  -- FK -> ERROR claro
--         CALL sp_asociar_proveedor_material_seguro(NULL, 4); -- not_null_violation: se propaga sin ocultar
