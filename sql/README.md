# Ejercicios del taller

Cada carpeta corresponde a una sección del enunciado. Se sugiere un archivo por ejercicio, por ejemplo `03_consultas_avanzadas/08_avance_inspeccion.sql`.

| Carpeta | Sección |
|---------|---------|
| `01_consultas_basicas` | 1. Consultas SQL básicas (15) |
| `02_consultas_intermedias` | 2. Consultas SQL intermedias (20) |
| `03_consultas_avanzadas` | 3. Consultas SQL avanzadas (25) |
| `04_vistas` | 4. Vistas y vistas materializadas (8) |
| `05_procedimientos` | 5. Procedimientos almacenados (15) |
| `06_funciones` | 6. Funciones almacenadas (8) |
| `07_triggers` | 7. Triggers (15) |

Esta carpeta se monta dentro del contenedor en `/sql`, así que puedes ejecutar un archivo directamente:

```bash
docker compose exec postgres psql -U textil_admin -d produccion_textil -f /sql/01_consultas_basicas/01_materiales.sql
```

Estos archivos **no** se ejecutan automáticamente al crear la base de datos. Solo se cargan de forma automática los archivos de `db/init/`.
