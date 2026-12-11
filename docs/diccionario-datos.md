# Diccionario de datos y decisiones de diseño

## 1. Tablas

| # | Tabla | Origen | Propósito |
|---|-------|--------|-----------|
| 1 | `estados_registro` | **Adicional** | Catálogo `activo` / `inactivo` |
| 2 | `estados_maquina` | **Adicional** | Catálogo `disponible` / `en_mantenimiento` / `inactiva` |
| 3 | `estados_orden` | **Adicional** | Catálogo de estados de orden, con la marca `es_final` |
| 4 | `transiciones_estado_orden` | **Adicional** | Cambios de estado permitidos para una orden |
| 5 | `estados_operacion` | **Adicional** | Catálogo de estados de operación |
| 6 | `tipos_identificacion` | **Adicional** | NIT, CC, CE, pasaporte |
| 7 | `departamentos` | **Adicional** | Departamentos de Colombia |
| 8 | `ciudades` | **Adicional** | Ciudad de cada proveedor (depende del departamento) |
| 9 | `unidades_medida` | Enunciado | metro, kilogramo, unidad, cono |
| 10 | `tallas` | **Adicional** | Talla de un producto, con orden de presentación |
| 11 | `colores` | **Adicional** | Color de un producto, con código HEX opcional |
| 12 | `proveedores` | Enunciado | Empresas o personas que suministran material |
| 13 | `categorias_material` | **Adicional** | Telas, hilos, botones y cierres, etc. |
| 14 | `materiales` | Enunciado | Insumos y su saldo derivado |
| 15 | `proveedor_material` | Enunciado | Relación N:M proveedor ↔ material |
| 16 | `categorias_producto` | Enunciado | Camisetas, pantalones, uniformes… |
| 17 | `productos` | Enunciado | Prendas fabricadas |
| 18 | `areas` | Enunciado | Áreas productivas |
| 19 | `operarios` | Enunciado | Personas que ejecutan o inspeccionan |
| 20 | `maquinas` | Enunciado | Equipos por área |
| 21 | `ordenes_produccion` | Enunciado | Órdenes de fabricación |
| 22 | `tipos_operacion` | Enunciado | Corte, confección, acabado, empaque |
| 23 | `operaciones` | Enunciado | Trabajo por etapa, área, operario y máquina |
| 24 | `entradas_inventario` | Enunciado | Movimientos de entrada (inmutables) |
| 25 | `consumos_material` | Enunciado | Movimientos de salida (inmutables) |
| 26 | `inspecciones_calidad` | Enunciado | Resultados de calidad |
| 27 | `auditoria` | Enunciado | Trazabilidad de cambios |

**Total: 27 tablas**, 16 pedidas por el enunciado y 11 adicionales.

## 2. Normalización aplicada

- **1FN:** todos los atributos son atómicos. Nombres y apellidos van por separado, y talla y color son columnas independientes.
- **2FN:** la única tabla con clave compuesta es `proveedor_material` (`proveedor_id`, `material_id`), y su atributo `fecha_asociacion` depende de la clave completa.
- **3FN / BCNF:** se eliminaron las dependencias transitivas creando catálogos:
  - `ciudad → departamento` se separó en `ciudades` y `departamentos`, porque guardar la ciudad como texto en proveedores repetiría el departamento y permitiría escrituras distintas de la misma ciudad.
  - `tipo_identificacion` se guarda en un catálogo propio para que no haya valores como “Nit”, “NIT” y “nit” mezclados.
  - `talla` y `color` se guardan como catálogos; así los ejercicios avanzados 16 (pares por categoría y color) comparan claves, no texto libre.
  - Los **estados** están en tablas catálogo con **clave natural** (`codigo`). Los valores válidos viven en datos, no en `CHECK` repetidos, y las consultas siguen escribiéndose `WHERE estado = 'en_proceso'` sin hacer `JOIN`.
- **Atributo derivado controlado:** `materiales.existencia_actual` es un saldo derivado de entradas menos consumos. Se guarda (desnormalización justificada) porque la regla 5 lo exige y porque permite bloquear la fila del material (`SELECT … FOR UPDATE`) para evitar saldos negativos ante concurrencia. Su coherencia la debe garantizar una única ruta de escritura (procedimientos 5.7 y 5.8, o el trigger 7.15).

## 3. Reglas garantizadas de forma declarativa

| Regla | Mecanismo |
|-------|-----------|
| Tipo + número de identificación único del proveedor | `UNIQUE (tipo_identificacion_id, numero_identificacion)` |
| Proveedor de una entrada previamente asociado al material | FK compuesta `entradas_inventario (proveedor_id, material_id) → proveedor_material` |
| Existencia nunca negativa | `CHECK (existencia_actual >= 0)` |
| Cantidades de inventario positivas | `CHECK (cantidad > 0)` en entradas y consumos |
| Cantidad planificada entera > 0 | `INTEGER` + `CHECK (cantidad_planificada > 0)` |
| Fecha real solo en órdenes finalizadas | `ck_ordenes_fecha_real` |
| Finalización de operación no anterior al inicio | `ck_operaciones_fechas` |
| Fechas coherentes con el estado de la operación | `ck_operaciones_estado_fechas` |
| Inspeccionadas > 0 e igual a aprobadas + rechazadas | `ck_inspecciones_*` |
| No eliminar productos con órdenes | FK `ON DELETE RESTRICT` |
| Estados válidos | FK hacia los catálogos de estado |

## 4. Reglas que requieren triggers o procedimientos (ejercicios del taller)

Estas reglas dependen de **otras filas** o del **estado anterior** de un registro, por lo que un `CHECK` no basta:

- Orden creada solo con un producto activo (7.3)
- Operación solo en una orden en proceso, con operario activo del área y máquina disponible del área (7.4–7.6)
- Inmutabilidad de entradas y consumos (7.7)
- No reabrir órdenes finalizadas o canceladas (7.10), apoyándose en `transiciones_estado_orden`
- Total inspeccionado ≤ cantidad planificada ante concurrencia (5.12)
- Actualización atómica del saldo y bloqueo ante consumos concurrentes (5.7, 5.8, 7.15)

## 5. Datos de prueba incluidos

| Caso pedido | Dónde está |
|-------------|------------|
| Órdenes en los 4 estados | OP-2026-001…010 |
| Materiales sin movimientos | MAT-010, MAT-011, MAT-012 |
| Existencias bajas | MAT-002, MAT-004, MAT-009 (y los que no tienen movimientos) |
| Material sin proveedor | MAT-011 |
| Operaciones sin máquina | Empaque de OP-001, varias de OP-002, una de OP-004 y OP-009 |
| Orden en proceso sin operaciones | OP-2026-005 |
| Órdenes sin inspecciones | OP-004, 005, 006, 007, 008, 010 |
| Tasas de rechazo baja / media / alta | OP-001 (4 %), OP-003 (3,3 %) / OP-009 (8,3 %) / OP-002 (20 %) |
| Empate en la inspección más reciente | OP-009, dos inspecciones el 2026-12-02 09:00 |
| Producto con orden finalizada y cancelada | PRD-004 |
| Operario con todos los tipos completados | Kevin Suárez (Línea modular, OP-009) |
| Orden vencida sin operaciones en proceso | OP-003 (en proceso) y OP-010 (planificada) |
| Proveedores sin teléfono / sin ciudad / inactivo | Hilos y Botones, Empaques del Caribe / Global Fabrics / Telas Pacífico |
| Categoría sin productos, área sin operarios, máquina nunca asignada | Chaquetas, Diseño, EMP-01 |
| Pares de productos con misma categoría y color | PRD-001 y PRD-002 (Camisetas, Blanco) |
