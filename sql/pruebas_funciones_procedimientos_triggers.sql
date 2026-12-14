-- =====================================================================
--  PRUEBAS de 05_procedimientos, 06_funciones y 07_triggers
--  Ejecutar con psql (no deja cambios: todo termina en ROLLBACK):
--    docker compose exec postgres psql -U textil_admin -d produccion_textil \
--        -f /sql/pruebas_funciones_procedimientos_triggers.sql
--  ON_ERROR_ROLLBACK hace que un error esperado no aborte la transacción.
-- =====================================================================
\set ON_ERROR_ROLLBACK on
\echo '================ FUNCIONES ================'
BEGIN;

\echo '--- 6.1 operarios activos por área (Diseño = 0, Confección = 2 porque Paola está inactiva)'
SELECT id, nombre, fn_operarios_activos_area(id) AS activos FROM areas ORDER BY id;

\echo '--- 6.2 y 6.3 existencia y existencia baja'
SELECT codigo, fn_existencia_material(id) AS existencia, existencia_minima,
       fn_material_existencia_baja(id) AS baja
FROM materiales ORDER BY codigo;

\echo '--- 6.4 nombre completo'
SELECT id, fn_nombre_completo_operario(id) FROM operarios ORDER BY id LIMIT 3;

\echo '--- 6.5 y 6.8 tasa de aprobación y clasificación del rechazo'
SELECT codigo, fn_tasa_aprobacion_orden(id) AS aprobacion,
       100 - fn_tasa_aprobacion_orden(id) AS rechazo,
       fn_clasificar_tasa_rechazo(100 - fn_tasa_aprobacion_orden(id)) AS clasificacion
FROM ordenes_produccion ORDER BY codigo;

\echo '--- 6.6 órdenes en proceso del producto 2 (PRD-001)'
SELECT * FROM fn_ordenes_en_proceso_producto(2);

\echo '--- 6.7 materiales consumidos en la orden 3'
SELECT * FROM fn_materiales_consumidos_orden(3);

\echo '--- error esperado: material inexistente'
SELECT fn_existencia_material(999);

\echo '================ PROCEDIMIENTOS ================'
\echo '--- 5.1 proveedor nuevo y duplicado (error esperado)'
CALL sp_registrar_proveedor('NIT', '900111222-3', 'Telas de Prueba S.A.S.', 'ventas@prueba.com');
CALL sp_registrar_proveedor('NIT', '900111222-3', 'Repetido');

\echo '--- 5.2 material nuevo con saldo 0'
CALL sp_registrar_material('MAT-013', 'Cinta reflectiva 2 cm', 5, 'm', 30);
SELECT codigo, existencia_actual, unidad_medida_id FROM materiales WHERE codigo = 'MAT-013';

\echo '--- 5.3 activar/inactivar (y 7.1 updated_at cambia)'
SELECT updated_at AS antes FROM materiales WHERE id = 6;
CALL sp_cambiar_estado_material(6, 'activo');
SELECT estado, updated_at AS despues FROM materiales WHERE id = 6;
CALL sp_cambiar_estado_material(6, 'borrado');

\echo '--- 5.4 asociar (MAT-011 no tenía proveedor) y duplicado'
CALL sp_asociar_proveedor_material(1, 5);
CALL sp_asociar_proveedor_material(1, 5);
CALL sp_asociar_proveedor_material(6, 5);

\echo '--- 5.5 crear orden y producto inactivo'
CALL sp_crear_orden('OP-2026-011', 1, 75, current_date + 20);
CALL sp_crear_orden('OP-2026-012', 4, 10, current_date + 20);
CALL sp_crear_orden('OP-2026-013', 1, 0, current_date + 20);

\echo '--- 7.3 INSERT directo con producto inactivo (lo frena el trigger)'
INSERT INTO ordenes_produccion (codigo, producto_id, cantidad_planificada, fecha_prevista)
VALUES ('OP-X', 4, 5, current_date + 5);

\echo '--- 5.6 iniciar orden planificada y una finalizada'
CALL sp_iniciar_orden(1);
CALL sp_iniciar_orden(3);

\echo '--- 5.7 entrada: MAT-004 (id 11) 7 -> 22; proveedor no asociado (error)'
CALL sp_registrar_entrada(11, 3, 15, 'Compra de hilo blanco');
SELECT codigo, existencia_actual FROM materiales WHERE id = 11;
CALL sp_registrar_entrada(11, 1, 5);

\echo '--- 5.8 consumo e insuficiente'
CALL sp_registrar_consumo(10, 12, 4, 'Hilo negro');
SELECT codigo, existencia_actual FROM materiales WHERE id = 12;
CALL sp_registrar_consumo(10, 12, 9999);
CALL sp_registrar_consumo(3, 12, 1);

\echo '--- 7.15 INSERT directo sin procedimiento también está protegido'
INSERT INTO consumos_material (orden_id, material_id, cantidad) VALUES (10, 12, 9999);

\echo '--- 5.9 crear operación; máquina en mantenimiento; operario de otra área'
CALL sp_crear_operacion(10, 3, 3, 6, NULL, TRUE);
CALL sp_crear_operacion(10, 1, 1, 1, 1);
CALL sp_crear_operacion(10, 1, 1, 4);

\echo '--- 7.4 / 7.5 / 7.6 INSERT directos inválidos'
INSERT INTO operaciones (orden_id, tipo_operacion_id, area_id, operario_id) VALUES (3, 1, 1, 1);
INSERT INTO operaciones (orden_id, tipo_operacion_id, area_id, operario_id) VALUES (10, 2, 2, 3);
INSERT INTO operaciones (orden_id, tipo_operacion_id, area_id, operario_id, maquina_id) VALUES (10, 2, 2, 4, 3);

\echo '--- 5.10 + 7.11 completar operación (fecha la pone el trigger)'
CALL sp_completar_operacion(7);
SELECT id, estado, fecha_inicio, fecha_finalizacion FROM operaciones WHERE id = 7;
CALL sp_completar_operacion(13);

\echo '--- 7.13 cambio de máquina auditado'
UPDATE operaciones SET maquina_id = 5 WHERE id = 8;
SELECT tabla, registro_id, valor_anterior, valor_nuevo, usuario FROM auditoria WHERE tabla = 'operaciones';

\echo '--- 5.11 y 5.12 resumen e inspección'
CALL sp_resumen_inspeccion_orden(2);
CALL sp_registrar_inspeccion(2, 8, 50, 47, 3, 'Lote 3');
CALL sp_registrar_inspeccion(2, 8, 500, 500, 0);
CALL sp_registrar_inspeccion(2, 8, 10, 5, 3);
CALL sp_resumen_inspeccion_orden(2);

\echo '--- 7.9 INSERT directo con suma incorrecta'
INSERT INTO inspecciones_calidad (orden_id, inspector_id, unidades_inspeccionadas, unidades_aprobadas, unidades_rechazadas)
VALUES (2, 8, 10, 5, 3);

\echo '--- 5.13 tasas'
CALL sp_tasas_calidad_orden(5);
CALL sp_tasas_calidad_orden(10);

\echo '--- 5.14 finalizar: falla (faltan inspecciones) y luego éxito'
CALL sp_finalizar_orden(2);
CALL sp_registrar_inspeccion(2, 8, 30, 30, 0);
CALL sp_finalizar_orden(2);
SELECT codigo, estado, fecha_real_finalizacion IS NOT NULL AS tiene_fecha FROM ordenes_produccion WHERE id = 2;

\echo '--- 7.10 reabrir una finalizada / cancelar con operaciones en proceso'
UPDATE ordenes_produccion SET estado = 'en_proceso' WHERE id = 2;
UPDATE ordenes_produccion SET cantidad_planificada = 1 WHERE id = 2;
UPDATE ordenes_produccion SET estado = 'cancelada' WHERE id = 10;

\echo '--- 7.12 auditoría de estados de orden'
SELECT registro_id, valor_anterior, valor_nuevo FROM auditoria WHERE tabla = 'ordenes_produccion';

\echo '--- 5.15 asociación segura'
CALL sp_asociar_proveedor_material_seguro(2, 4);
CALL sp_asociar_proveedor_material_seguro(999, 4);
CALL sp_asociar_proveedor_material_seguro(NULL, 4);

\echo '--- 7.2 auditoría de proveedor'
UPDATE proveedores SET telefono = '6070000000' WHERE id = 3;
UPDATE proveedores SET razon_social = razon_social WHERE id = 3;   -- sin cambio real: no audita
SELECT registro_id, valor_anterior->>'telefono' AS antes, valor_nuevo->>'telefono' AS despues
FROM auditoria WHERE tabla = 'proveedores';

\echo '--- 7.7 inmutabilidad'
UPDATE entradas_inventario SET cantidad = 1 WHERE id = 1;
DELETE FROM consumos_material WHERE id = 1;
TRUNCATE consumos_material;

\echo '--- 7.8 cantidad no positiva'
INSERT INTO entradas_inventario (material_id, proveedor_id, cantidad) VALUES (2, 2, -5);

\echo '--- 7.14 eliminar producto con órdenes'
DELETE FROM productos WHERE id = 1;

ROLLBACK;
\echo 'FIN: todo se deshizo con ROLLBACK'
