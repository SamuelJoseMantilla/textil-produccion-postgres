-- =====================================================================
--  7. TRIGGERS (15)
--  Ejecutar DESPUÉS de 06_funciones y ANTES de 05_procedimientos.
--
--  Decisión de diseño (única vía de actualización del saldo):
--    El saldo materiales.existencia_actual SOLO lo modifican los triggers
--    AFTER INSERT de entradas_inventario y consumos_material (7.15).
--    Los procedimientos 5.7 y 5.8 validan e insertan el movimiento, y el
--    trigger actualiza el saldo dentro de la MISMA transacción. Así el
--    movimiento nunca se aplica dos veces y también queda protegido un
--    INSERT directo que no pase por los procedimientos.
--
--  Orden de disparo: PostgreSQL ejecuta los triggers del mismo momento
--  (BEFORE/AFTER) y tabla en orden alfabético de nombre; por eso los
--  nombres llevan prefijos numéricos donde el orden importa.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 7.1 updated_at en materiales al modificar un registro
--     (el campo ya existe en 01_esquema.sql; se agrega si faltara).
-- ---------------------------------------------------------------------
ALTER TABLE materiales
    ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT now();

CREATE OR REPLACE FUNCTION trg_fn_set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at := now();
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_materiales_updated_at ON materiales;
CREATE TRIGGER tg_materiales_updated_at
    BEFORE UPDATE ON materiales
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_set_updated_at();

-- ---------------------------------------------------------------------
-- 7.2 Auditoría de cambios en los datos principales de un proveedor.
--     Solo se registra si cambió alguno de los campos principales.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trg_fn_auditar_proveedor()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO auditoria (tabla, operacion, registro_id, valor_anterior, valor_nuevo)
    VALUES (
        TG_TABLE_NAME,
        TG_OP,
        OLD.id::TEXT,
        jsonb_build_object(
            'tipo_identificacion_id', OLD.tipo_identificacion_id,
            'numero_identificacion',  OLD.numero_identificacion,
            'razon_social',           OLD.razon_social,
            'correo',                 OLD.correo,
            'telefono',               OLD.telefono,
            'ciudad_id',              OLD.ciudad_id,
            'estado',                 OLD.estado),
        jsonb_build_object(
            'tipo_identificacion_id', NEW.tipo_identificacion_id,
            'numero_identificacion',  NEW.numero_identificacion,
            'razon_social',           NEW.razon_social,
            'correo',                 NEW.correo,
            'telefono',               NEW.telefono,
            'ciudad_id',              NEW.ciudad_id,
            'estado',                 NEW.estado)
    );
    RETURN NULL;   -- en un trigger AFTER el valor de retorno se ignora
END;
$$;

DROP TRIGGER IF EXISTS tg_proveedores_auditoria ON proveedores;
CREATE TRIGGER tg_proveedores_auditoria
    AFTER UPDATE ON proveedores
    FOR EACH ROW
    WHEN (    OLD.tipo_identificacion_id IS DISTINCT FROM NEW.tipo_identificacion_id
           OR OLD.numero_identificacion  IS DISTINCT FROM NEW.numero_identificacion
           OR OLD.razon_social           IS DISTINCT FROM NEW.razon_social
           OR OLD.correo                 IS DISTINCT FROM NEW.correo
           OR OLD.telefono               IS DISTINCT FROM NEW.telefono
           OR OLD.ciudad_id              IS DISTINCT FROM NEW.ciudad_id
           OR OLD.estado                 IS DISTINCT FROM NEW.estado)
    EXECUTE FUNCTION trg_fn_auditar_proveedor();

-- Mantener también proveedores.updated_at (reutiliza la función de 7.1)
DROP TRIGGER IF EXISTS tg_proveedores_updated_at ON proveedores;
CREATE TRIGGER tg_proveedores_updated_at
    BEFORE UPDATE ON proveedores
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_set_updated_at();

-- ---------------------------------------------------------------------
-- 7.3 Impedir crear una orden para un producto inactivo
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trg_fn_orden_producto_activo()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado VARCHAR(20);
BEGIN
    SELECT estado INTO v_estado
      FROM productos
     WHERE id = NEW.producto_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El producto % no existe', NEW.producto_id
            USING ERRCODE = 'foreign_key_violation';
    ELSIF v_estado <> 'activo' THEN
        RAISE EXCEPTION 'No se puede crear la orden: el producto % está %', NEW.producto_id, v_estado
            USING ERRCODE = 'check_violation';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_ordenes_producto_activo ON ordenes_produccion;
CREATE TRIGGER tg_ordenes_producto_activo
    BEFORE INSERT OR UPDATE OF producto_id ON ordenes_produccion
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_orden_producto_activo();

-- ---------------------------------------------------------------------
-- 7.4 Impedir registrar una operación si la orden no está en proceso.
--     FOR SHARE bloquea la fila de la orden hasta el fin de la
--     transacción: nadie puede finalizarla o cancelarla mientras tanto.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trg_fn_operacion_orden_en_proceso()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado VARCHAR(20);
BEGIN
    SELECT estado INTO v_estado
      FROM ordenes_produccion
     WHERE id = NEW.orden_id
       FOR SHARE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'La orden % no existe', NEW.orden_id
            USING ERRCODE = 'foreign_key_violation';
    ELSIF v_estado <> 'en_proceso' THEN
        RAISE EXCEPTION 'La orden % está "%"; solo se registran operaciones en órdenes en proceso',
                        NEW.orden_id, v_estado
            USING ERRCODE = 'check_violation';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_operaciones_01_orden_en_proceso ON operaciones;
CREATE TRIGGER tg_operaciones_01_orden_en_proceso
    BEFORE INSERT OR UPDATE OF orden_id ON operaciones
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_operacion_orden_en_proceso();

-- ---------------------------------------------------------------------
-- 7.5 El operario debe estar activo y pertenecer al área de la operación
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trg_fn_operacion_operario_valido()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado  VARCHAR(20);
    v_area_id SMALLINT;
BEGIN
    SELECT estado, area_id INTO v_estado, v_area_id
      FROM operarios
     WHERE id = NEW.operario_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El operario % no existe', NEW.operario_id
            USING ERRCODE = 'foreign_key_violation';
    ELSIF v_estado <> 'activo' THEN
        RAISE EXCEPTION 'El operario % está inactivo', NEW.operario_id
            USING ERRCODE = 'check_violation';
    ELSIF v_area_id <> NEW.area_id THEN
        RAISE EXCEPTION 'El operario % pertenece al área %, no al área % de la operación',
                        NEW.operario_id, v_area_id, NEW.area_id
            USING ERRCODE = 'check_violation';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_operaciones_02_operario_valido ON operaciones;
CREATE TRIGGER tg_operaciones_02_operario_valido
    BEFORE INSERT OR UPDATE OF operario_id, area_id ON operaciones
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_operacion_operario_valido();

-- ---------------------------------------------------------------------
-- 7.6 Máquina asignada: disponible y de la misma área (si se asigna)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trg_fn_operacion_maquina_valida()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado  VARCHAR(20);
    v_area_id SMALLINT;
BEGIN
    IF NEW.maquina_id IS NULL THEN
        RETURN NEW;               -- la máquina es opcional
    END IF;

    SELECT estado, area_id INTO v_estado, v_area_id
      FROM maquinas
     WHERE id = NEW.maquina_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'La máquina % no existe', NEW.maquina_id
            USING ERRCODE = 'foreign_key_violation';
    ELSIF v_estado <> 'disponible' THEN
        RAISE EXCEPTION 'La máquina % no está disponible (estado: %)', NEW.maquina_id, v_estado
            USING ERRCODE = 'check_violation';
    ELSIF v_area_id <> NEW.area_id THEN
        RAISE EXCEPTION 'La máquina % pertenece al área %, no al área % de la operación',
                        NEW.maquina_id, v_area_id, NEW.area_id
            USING ERRCODE = 'check_violation';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_operaciones_03_maquina_valida ON operaciones;
CREATE TRIGGER tg_operaciones_03_maquina_valida
    BEFORE INSERT OR UPDATE OF maquina_id, area_id ON operaciones
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_operacion_maquina_valida();

-- ---------------------------------------------------------------------
-- 7.7 Inmutabilidad de entradas y consumos: no UPDATE, DELETE ni TRUNCATE
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trg_fn_movimiento_inmutable()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE EXCEPTION 'Los registros de % son inmutables: no se permite %. Informe el error al docente.',
                    TG_TABLE_NAME, TG_OP
        USING ERRCODE = 'prohibited_sql_statement_attempted';
END;
$$;

DROP TRIGGER IF EXISTS tg_entradas_inmutable ON entradas_inventario;
CREATE TRIGGER tg_entradas_inmutable
    BEFORE UPDATE OR DELETE ON entradas_inventario
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_movimiento_inmutable();

DROP TRIGGER IF EXISTS tg_entradas_no_truncate ON entradas_inventario;
CREATE TRIGGER tg_entradas_no_truncate
    BEFORE TRUNCATE ON entradas_inventario
    FOR EACH STATEMENT
    EXECUTE FUNCTION trg_fn_movimiento_inmutable();

DROP TRIGGER IF EXISTS tg_consumos_inmutable ON consumos_material;
CREATE TRIGGER tg_consumos_inmutable
    BEFORE UPDATE OR DELETE ON consumos_material
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_movimiento_inmutable();

DROP TRIGGER IF EXISTS tg_consumos_no_truncate ON consumos_material;
CREATE TRIGGER tg_consumos_no_truncate
    BEFORE TRUNCATE ON consumos_material
    FOR EACH STATEMENT
    EXECUTE FUNCTION trg_fn_movimiento_inmutable();

-- ---------------------------------------------------------------------
-- 7.8 Cantidades positivas en entradas y consumos.
--     Restricciones declarativas complementarias (YA existen en
--     01_esquema.sql, son la garantía definitiva aunque se desactive un
--     trigger):
--       entradas_inventario: CONSTRAINT ck_entradas_cantidad_positiva CHECK (cantidad > 0)
--       consumos_material:   CONSTRAINT ck_consumos_cantidad_positiva CHECK (cantidad > 0)
--     El trigger da un mensaje claro antes de que actúe el CHECK.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trg_fn_cantidad_positiva()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.cantidad IS NULL OR NEW.cantidad <= 0 THEN
        RAISE EXCEPTION 'La cantidad de % debe ser mayor que cero (recibido: %)',
                        TG_TABLE_NAME, NEW.cantidad
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_entradas_01_cantidad_positiva ON entradas_inventario;
CREATE TRIGGER tg_entradas_01_cantidad_positiva
    BEFORE INSERT ON entradas_inventario
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_cantidad_positiva();

DROP TRIGGER IF EXISTS tg_consumos_01_cantidad_positiva ON consumos_material;
CREATE TRIGGER tg_consumos_01_cantidad_positiva
    BEFORE INSERT ON consumos_material
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_cantidad_positiva();

-- ---------------------------------------------------------------------
-- 7.9 Inspecciones: inspeccionadas > 0 e iguales a aprobadas + rechazadas.
--     Restricciones declarativas complementarias (YA existen en el esquema):
--       ck_inspecciones_positivas    CHECK (unidades_inspeccionadas > 0)
--       ck_inspecciones_no_negativas CHECK (aprobadas >= 0 AND rechazadas >= 0)
--       ck_inspecciones_suma         CHECK (inspeccionadas = aprobadas + rechazadas)
--     La validación de "orden en proceso" y "total <= planificada" con
--     bloqueo está en el procedimiento 5.12.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trg_fn_inspeccion_cantidades()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.unidades_inspeccionadas IS NULL OR NEW.unidades_inspeccionadas <= 0 THEN
        RAISE EXCEPTION 'Las unidades inspeccionadas deben ser mayores que cero'
            USING ERRCODE = 'check_violation';
    END IF;

    IF NEW.unidades_aprobadas < 0 OR NEW.unidades_rechazadas < 0 THEN
        RAISE EXCEPTION 'Aprobadas y rechazadas no pueden ser negativas'
            USING ERRCODE = 'check_violation';
    END IF;

    IF NEW.unidades_inspeccionadas <> NEW.unidades_aprobadas + NEW.unidades_rechazadas THEN
        RAISE EXCEPTION 'Inspeccionadas (%) debe ser igual a aprobadas (%) + rechazadas (%)',
                        NEW.unidades_inspeccionadas, NEW.unidades_aprobadas, NEW.unidades_rechazadas
            USING ERRCODE = 'check_violation';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_inspecciones_cantidades ON inspecciones_calidad;
CREATE TRIGGER tg_inspecciones_cantidades
    BEFORE INSERT OR UPDATE ON inspecciones_calidad
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_inspeccion_cantidades();

-- ---------------------------------------------------------------------
-- 7.10 Impedir reabrir o cambiar el estado de una orden finalizada o
--      cancelada. Usa los catálogos estados_orden.es_final y
--      transiciones_estado_orden del esquema. Además aplica la regla 9:
--      para cancelar, ninguna operación puede estar pendiente/en proceso.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trg_fn_orden_transicion_estado()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF (SELECT es_final FROM estados_orden WHERE codigo = OLD.estado) THEN
        RAISE EXCEPTION 'La orden % está "%" y no puede cambiar de estado ni reabrirse',
                        OLD.codigo, OLD.estado
            USING ERRCODE = 'check_violation';
    END IF;

    IF NOT EXISTS (SELECT 1
                     FROM transiciones_estado_orden
                    WHERE estado_origen  = OLD.estado
                      AND estado_destino = NEW.estado) THEN
        RAISE EXCEPTION 'Transición no permitida para la orden %: % -> %',
                        OLD.codigo, OLD.estado, NEW.estado
            USING ERRCODE = 'check_violation';
    END IF;

    IF NEW.estado = 'cancelada' AND EXISTS (
           SELECT 1 FROM operaciones
            WHERE orden_id = OLD.id
              AND estado IN ('pendiente', 'en_proceso')) THEN
        RAISE EXCEPTION 'No se puede cancelar la orden %: tiene operaciones pendientes o en proceso',
                        OLD.codigo
            USING ERRCODE = 'check_violation';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_ordenes_transicion_estado ON ordenes_produccion;
CREATE TRIGGER tg_ordenes_transicion_estado
    BEFORE UPDATE OF estado ON ordenes_produccion
    FOR EACH ROW
    WHEN (OLD.estado IS DISTINCT FROM NEW.estado)
    EXECUTE FUNCTION trg_fn_orden_transicion_estado();

-- Bloquea también cualquier otro cambio (cantidad, producto...) en una
-- orden ya cerrada.
CREATE OR REPLACE FUNCTION trg_fn_orden_cerrada_inmutable()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF OLD.estado IN ('finalizada', 'cancelada') THEN
        RAISE EXCEPTION 'La orden % está "%" y no admite modificaciones', OLD.codigo, OLD.estado
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_ordenes_cerrada_inmutable ON ordenes_produccion;
CREATE TRIGGER tg_ordenes_cerrada_inmutable
    BEFORE UPDATE ON ordenes_produccion
    FOR EACH ROW
    WHEN (OLD.estado = NEW.estado AND OLD IS DISTINCT FROM NEW)
    EXECUTE FUNCTION trg_fn_orden_cerrada_inmutable();

-- ---------------------------------------------------------------------
-- 7.11 Al completar una operación registrar la fecha de finalización y
--      validar que no sea anterior al inicio.
--      (El CHECK ck_operaciones_fechas del esquema es el respaldo
--       declarativo de la misma regla.)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trg_fn_operacion_completar()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.estado = 'completada' AND OLD.estado IS DISTINCT FROM 'completada' THEN
        IF NEW.fecha_inicio IS NULL THEN
            RAISE EXCEPTION 'La operación % no tiene fecha de inicio; no puede completarse', NEW.id
                USING ERRCODE = 'check_violation';
        END IF;

        NEW.fecha_finalizacion := COALESCE(NEW.fecha_finalizacion, now());

        IF NEW.fecha_finalizacion < NEW.fecha_inicio THEN
            RAISE EXCEPTION 'La finalización (%) no puede ser anterior al inicio (%)',
                            NEW.fecha_finalizacion, NEW.fecha_inicio
                USING ERRCODE = 'check_violation';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_operaciones_04_completar ON operaciones;
CREATE TRIGGER tg_operaciones_04_completar
    BEFORE UPDATE OF estado ON operaciones
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_operacion_completar();

-- ---------------------------------------------------------------------
-- 7.12 Auditoría del cambio de estado de una orden (anterior y nuevo)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trg_fn_auditar_estado_orden()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO auditoria (tabla, operacion, registro_id, valor_anterior, valor_nuevo)
    VALUES (TG_TABLE_NAME, TG_OP, NEW.id::TEXT,
            jsonb_build_object('estado', OLD.estado),
            jsonb_build_object('estado', NEW.estado,
                               'fecha_real_finalizacion', NEW.fecha_real_finalizacion));
    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS tg_ordenes_auditar_estado ON ordenes_produccion;
CREATE TRIGGER tg_ordenes_auditar_estado
    AFTER UPDATE OF estado ON ordenes_produccion
    FOR EACH ROW
    WHEN (OLD.estado IS DISTINCT FROM NEW.estado)
    EXECUTE FUNCTION trg_fn_auditar_estado_orden();

-- ---------------------------------------------------------------------
-- 7.13 Auditoría del cambio de máquina de una operación, con fecha y
--      usuario de base de datos (columnas usuario y fecha de auditoria
--      toman current_user y now() por defecto; aquí se escriben explícitas).
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trg_fn_auditar_maquina_operacion()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO auditoria (tabla, operacion, registro_id, valor_anterior, valor_nuevo, usuario, fecha)
    VALUES (TG_TABLE_NAME, TG_OP, NEW.id::TEXT,
            jsonb_build_object('maquina_id', OLD.maquina_id),
            jsonb_build_object('maquina_id', NEW.maquina_id),
            current_user,
            now());
    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS tg_operaciones_auditar_maquina ON operaciones;
CREATE TRIGGER tg_operaciones_auditar_maquina
    AFTER UPDATE OF maquina_id ON operaciones
    FOR EACH ROW
    WHEN (OLD.maquina_id IS DISTINCT FROM NEW.maquina_id)
    EXECUTE FUNCTION trg_fn_auditar_maquina_operacion();

-- ---------------------------------------------------------------------
-- 7.14 Impedir eliminar un producto con órdenes asociadas.
--      Clave foránea complementaria (YA existe en el esquema):
--        ordenes_produccion.producto_id REFERENCES productos (id) ON DELETE RESTRICT
--      La FK es la garantía; el trigger da un mensaje de negocio claro.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trg_fn_producto_sin_ordenes()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_ordenes INTEGER;
BEGIN
    SELECT count(*) INTO v_ordenes
      FROM ordenes_produccion
     WHERE producto_id = OLD.id;

    IF v_ordenes > 0 THEN
        RAISE EXCEPTION 'No se puede eliminar el producto % (%): tiene % orden(es) asociada(s). Inactívelo en su lugar.',
                        OLD.codigo, OLD.nombre, v_ordenes
            USING ERRCODE = 'foreign_key_violation';
    END IF;

    RETURN OLD;    -- en BEFORE DELETE se retorna OLD para que el borrado continúe
END;
$$;

DROP TRIGGER IF EXISTS tg_productos_sin_ordenes ON productos;
CREATE TRIGGER tg_productos_sin_ordenes
    BEFORE DELETE ON productos
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_producto_sin_ordenes();

-- ---------------------------------------------------------------------
-- 7.15 Única ruta de escritura del saldo, segura ante concurrencia.
--
--  a) BEFORE INSERT (validaciones de negocio de la regla 5):
--     - entrada: material activo y proveedor activo (la asociación
--       proveedor-material la garantiza la FK compuesta del esquema).
--     - consumo: material activo y orden en proceso (FOR SHARE).
--  b) AFTER INSERT (actualización del saldo):
--     - entrada:  UPDATE ... SET existencia = existencia + cantidad
--     - consumo:  UPDATE ... SET existencia = existencia - cantidad
--                 WHERE id = ... AND existencia_actual >= cantidad
--
--  ¿Por qué no queda saldo negativo con dos sesiones a la vez?
--   El UPDATE toma un bloqueo de fila (ROW EXCLUSIVE sobre la fila del
--   material). Si la sesión A ya actualizó el material y no ha hecho
--   COMMIT, la sesión B se queda ESPERANDO en su UPDATE. Cuando A
--   confirma, B (en READ COMMITTED) vuelve a evaluar el WHERE sobre la
--   versión nueva de la fila: si ya no alcanza la existencia, el UPDATE
--   no afecta filas (NOT FOUND) y el trigger lanza error, deshaciendo
--   también el INSERT del consumo de B. En REPEATABLE READ/SERIALIZABLE
--   B recibe un error de serialización: tampoco queda negativo.
--   El CHECK ck_materiales_existencia_no_negativa es la última barrera.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION trg_fn_entrada_validar()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado_material  VARCHAR(20);
    v_estado_proveedor VARCHAR(20);
BEGIN
    SELECT estado INTO v_estado_material FROM materiales WHERE id = NEW.material_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El material % no existe', NEW.material_id USING ERRCODE = 'foreign_key_violation';
    ELSIF v_estado_material <> 'activo' THEN
        RAISE EXCEPTION 'El material % está inactivo', NEW.material_id USING ERRCODE = 'check_violation';
    END IF;

    SELECT estado INTO v_estado_proveedor FROM proveedores WHERE id = NEW.proveedor_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El proveedor % no existe', NEW.proveedor_id USING ERRCODE = 'foreign_key_violation';
    ELSIF v_estado_proveedor <> 'activo' THEN
        RAISE EXCEPTION 'El proveedor % está inactivo', NEW.proveedor_id USING ERRCODE = 'check_violation';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_entradas_02_validar ON entradas_inventario;
CREATE TRIGGER tg_entradas_02_validar
    BEFORE INSERT ON entradas_inventario
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_entrada_validar();

CREATE OR REPLACE FUNCTION trg_fn_entrada_sumar_saldo()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE materiales
       SET existencia_actual = existencia_actual + NEW.cantidad
     WHERE id = NEW.material_id;
    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS tg_entradas_sumar_saldo ON entradas_inventario;
CREATE TRIGGER tg_entradas_sumar_saldo
    AFTER INSERT ON entradas_inventario
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_entrada_sumar_saldo();

CREATE OR REPLACE FUNCTION trg_fn_consumo_validar()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_estado_material VARCHAR(20);
    v_estado_orden    VARCHAR(20);
BEGIN
    SELECT estado INTO v_estado_material FROM materiales WHERE id = NEW.material_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El material % no existe', NEW.material_id USING ERRCODE = 'foreign_key_violation';
    ELSIF v_estado_material <> 'activo' THEN
        RAISE EXCEPTION 'El material % está inactivo', NEW.material_id USING ERRCODE = 'check_violation';
    END IF;

    SELECT estado INTO v_estado_orden
      FROM ordenes_produccion
     WHERE id = NEW.orden_id
       FOR SHARE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La orden % no existe', NEW.orden_id USING ERRCODE = 'foreign_key_violation';
    ELSIF v_estado_orden <> 'en_proceso' THEN
        RAISE EXCEPTION 'La orden % está "%"; solo se registran consumos en órdenes en proceso',
                        NEW.orden_id, v_estado_orden USING ERRCODE = 'check_violation';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS tg_consumos_02_validar ON consumos_material;
CREATE TRIGGER tg_consumos_02_validar
    BEFORE INSERT ON consumos_material
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_consumo_validar();

CREATE OR REPLACE FUNCTION trg_fn_consumo_restar_saldo()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_disponible NUMERIC(14, 3);
BEGIN
    UPDATE materiales
       SET existencia_actual = existencia_actual - NEW.cantidad
     WHERE id = NEW.material_id
       AND existencia_actual >= NEW.cantidad;   -- condición evaluada con la fila bloqueada

    IF NOT FOUND THEN
        SELECT existencia_actual INTO v_disponible FROM materiales WHERE id = NEW.material_id;
        RAISE EXCEPTION 'Existencia insuficiente del material %: disponible %, solicitado %',
                        NEW.material_id, v_disponible, NEW.cantidad
            USING ERRCODE = 'check_violation';
    END IF;

    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS tg_consumos_restar_saldo ON consumos_material;
CREATE TRIGGER tg_consumos_restar_saldo
    AFTER INSERT ON consumos_material
    FOR EACH ROW
    EXECUTE FUNCTION trg_fn_consumo_restar_saldo();

-- =====================================================================
--  Prueba de concurrencia 7.15 (dos ventanas de psql o dos Query Tool)
--  Material MAT-004 (id 11) tiene 7 conos. Orden 10 (OP-2026-004) está
--  en proceso.
--
--  SESIÓN A                                  SESIÓN B
--  BEGIN;                                    BEGIN;
--  INSERT INTO consumos_material
--    (orden_id, material_id, cantidad)
--    VALUES (10, 11, 5);
--  -- A bloquea la fila del material 11
--                                            INSERT INTO consumos_material
--                                              (orden_id, material_id, cantidad)
--                                              VALUES (10, 11, 5);
--                                            -- B queda ESPERANDO (bloqueada)
--  COMMIT;
--                                            -- B se despierta, reevalúa:
--                                            -- 2 >= 5 es falso -> ERROR
--                                            -- "Existencia insuficiente..."
--                                            ROLLBACK;
--  SELECT existencia_actual FROM materiales WHERE id = 11;  -- 2.000, nunca -3
--
--  En una tercera sesión, mientras B espera, se ve el bloqueo con:
--  SELECT pid, wait_event_type, wait_event, state, left(query, 60)
--    FROM pg_stat_activity WHERE datname = current_database();
-- =====================================================================
