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

## Consultas intermedias, avanzadas y vistas (secciones 2, 3 y 4)

Cada archivo trae en su encabezado el enunciado, una explicación breve y el resultado esperado con los datos de prueba (`Prueba:`).

- **Parámetros:** los ejercicios que piden «una cantidad indicada», «un período indicado», etc. tienen un CTE `parametros` al inicio. Cambie los valores ahí; funciona igual en psql y en pgAdmin.
- **Fechas:** los intervalos incluyen ambos límites (`>= desde AND < hasta + 1`), así se cubre todo el último día aunque la columna tenga hora.
- **Orden de las vistas:** `04_vistas/07` y `04_vistas/08` usan las vistas de `05` y `06`, así que ejecute la carpeta en orden. La `07` termina en `ROLLBACK`, por lo que la inspección de prueba no queda guardada.
- **3.22** usa `CURRENT_DATE`, así que su resultado cambia según el día.

Ejecutar una carpeta completa:

```bash
# Linux / macOS
for f in sql/04_vistas/*.sql; do docker compose exec -T postgres psql -U textil_admin -d produccion_textil -f "/$f"; done
```

```powershell
# Windows (PowerShell)
Get-ChildItem sql/04_vistas/*.sql | ForEach-Object { docker compose exec -T postgres psql -U textil_admin -d produccion_textil -f "/sql/04_vistas/$($_.Name)" }
```
