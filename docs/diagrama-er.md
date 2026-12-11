# Diagrama entidad-relación

GitHub dibuja este diagrama automáticamente. También puedes pegarlo en <https://mermaid.live> para exportarlo como PNG o SVG.

También hay una versión en imagen: [`diagrama-er.png`](diagrama-er.png).

> Por legibilidad, los catálogos de estado (`estados_registro`, `estados_maquina`, `estados_orden`, `estados_operacion`) aparecen en un diagrama aparte, al final.

## Modelo principal

```mermaid
erDiagram
    tipos_identificacion ||--o{ proveedores : "identifica"
    tipos_identificacion ||--o{ operarios : "identifica"
    departamentos ||--o{ ciudades : "contiene"
    ciudades |o--o{ proveedores : "ubica"

    proveedores ||--o{ proveedor_material : "suministra"
    materiales ||--o{ proveedor_material : "es suministrado"
    unidades_medida ||--o{ materiales : "mide"
    categorias_material ||--o{ materiales : "clasifica"

    categorias_producto ||--o{ productos : "agrupa"
    tallas ||--o{ productos : "talla"
    colores ||--o{ productos : "color"

    areas ||--o{ operarios : "emplea"
    areas ||--o{ maquinas : "tiene"

    productos ||--o{ ordenes_produccion : "se fabrica en"
    ordenes_produccion ||--o{ operaciones : "registra"
    tipos_operacion ||--o{ operaciones : "tipifica"
    areas ||--o{ operaciones : "ejecuta"
    operarios ||--o{ operaciones : "realiza"
    maquinas |o--o{ operaciones : "se usa en"

    proveedor_material ||--o{ entradas_inventario : "autoriza"
    materiales ||--o{ entradas_inventario : "ingresa"
    proveedores ||--o{ entradas_inventario : "entrega"
    ordenes_produccion ||--o{ consumos_material : "consume"
    materiales ||--o{ consumos_material : "se consume"

    ordenes_produccion ||--o{ inspecciones_calidad : "se inspecciona"
    operarios ||--o{ inspecciones_calidad : "inspecciona"

    tipos_identificacion {
        smallint id PK
        varchar codigo UK
        varchar nombre UK
    }
    departamentos {
        smallint id PK
        varchar nombre UK
    }
    ciudades {
        int id PK
        smallint departamento_id FK
        varchar nombre "UK con departamento"
    }
    proveedores {
        int id PK
        smallint tipo_identificacion_id FK "UK con numero"
        varchar numero_identificacion "UK con tipo"
        varchar razon_social
        varchar correo
        varchar telefono "opcional"
        int ciudad_id FK "opcional"
        varchar estado FK
        timestamptz fecha_registro
        timestamptz updated_at
    }
    unidades_medida {
        smallint id PK
        varchar nombre UK
        varchar simbolo UK
    }
    categorias_material {
        smallint id PK
        varchar nombre UK
        varchar estado FK
    }
    materiales {
        int id PK
        varchar codigo UK
        varchar nombre
        smallint categoria_material_id FK
        smallint unidad_medida_id FK
        numeric existencia_actual "mayor o igual a 0"
        numeric existencia_minima
        varchar estado FK
        timestamptz fecha_registro
        timestamptz updated_at
    }
    proveedor_material {
        int proveedor_id PK, FK
        int material_id PK, FK
        timestamptz fecha_asociacion
    }
    categorias_producto {
        smallint id PK
        varchar nombre UK
        varchar estado FK
    }
    tallas {
        smallint id PK
        varchar codigo UK
        varchar nombre
        smallint orden_presentacion UK
    }
    colores {
        smallint id PK
        varchar nombre UK
        char codigo_hex
    }
    productos {
        int id PK
        varchar codigo UK
        varchar nombre
        smallint categoria_id FK
        text descripcion
        smallint talla_id FK
        smallint color_id FK
        varchar estado FK
        timestamptz fecha_registro
    }
    areas {
        smallint id PK
        varchar nombre UK
        varchar estado FK
    }
    operarios {
        int id PK
        smallint tipo_identificacion_id FK
        varchar documento UK
        varchar nombres
        varchar apellidos
        varchar correo UK
        smallint area_id FK
        date fecha_vinculacion
        varchar estado FK
    }
    maquinas {
        int id PK
        varchar codigo UK
        varchar nombre
        smallint area_id FK
        varchar estado FK
        timestamptz fecha_registro
    }
    ordenes_produccion {
        int id PK
        varchar codigo UK
        int producto_id FK
        int cantidad_planificada "mayor que 0"
        varchar estado FK
        timestamptz fecha_creacion
        date fecha_prevista
        timestamptz fecha_real_finalizacion "solo si finalizada"
    }
    tipos_operacion {
        smallint id PK
        varchar nombre UK
        smallint orden_presentacion UK
    }
    operaciones {
        int id PK
        int orden_id FK
        smallint tipo_operacion_id FK
        smallint area_id FK
        int operario_id FK
        int maquina_id FK "opcional"
        timestamptz fecha_inicio
        timestamptz fecha_finalizacion "no anterior al inicio"
        varchar estado FK
    }
    entradas_inventario {
        bigint id PK
        int material_id FK
        int proveedor_id FK
        numeric cantidad "mayor que 0"
        timestamptz fecha_entrada
        text observacion
    }
    consumos_material {
        bigint id PK
        int orden_id FK
        int material_id FK
        numeric cantidad "mayor que 0"
        timestamptz fecha_consumo
        text observacion
    }
    inspecciones_calidad {
        bigint id PK
        int orden_id FK
        int inspector_id FK
        timestamptz fecha_inspeccion
        int unidades_inspeccionadas "igual a aprobadas mas rechazadas"
        int unidades_aprobadas
        int unidades_rechazadas
        text observacion
    }
    auditoria {
        bigint id PK
        varchar tabla
        varchar operacion "INSERT, UPDATE o DELETE"
        text registro_id
        jsonb valor_anterior
        jsonb valor_nuevo
        varchar usuario
        timestamptz fecha
    }
```

## Catálogos de estado

```mermaid
erDiagram
    estados_registro ||--o{ proveedores : "estado"
    estados_registro ||--o{ materiales : "estado"
    estados_registro ||--o{ categorias_material : "estado"
    estados_registro ||--o{ categorias_producto : "estado"
    estados_registro ||--o{ productos : "estado"
    estados_registro ||--o{ areas : "estado"
    estados_registro ||--o{ operarios : "estado"
    estados_maquina ||--o{ maquinas : "estado"
    estados_orden ||--o{ ordenes_produccion : "estado"
    estados_orden ||--o{ transiciones_estado_orden : "origen"
    estados_orden ||--o{ transiciones_estado_orden : "destino"
    estados_operacion ||--o{ operaciones : "estado"

    estados_registro {
        varchar codigo PK "activo, inactivo"
        varchar descripcion
    }
    estados_maquina {
        varchar codigo PK "disponible, en_mantenimiento, inactiva"
        varchar descripcion
    }
    estados_orden {
        varchar codigo PK "planificada, en_proceso, finalizada, cancelada"
        varchar descripcion
        boolean es_final
    }
    transiciones_estado_orden {
        varchar estado_origen PK, FK
        varchar estado_destino PK, FK
    }
    estados_operacion {
        varchar codigo PK "pendiente, en_proceso, completada, cancelada"
        varchar descripcion
    }
```

`auditoria` no tiene claves foráneas a propósito: guarda el nombre de la tabla y el id como texto, así puede registrar cambios de cualquier tabla y conservar el historial aunque el registro original se elimine.
