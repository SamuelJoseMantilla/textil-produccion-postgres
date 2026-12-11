# 🧵 Sistema de Producción Textil — PostgreSQL + Docker

Base de datos relacional en **PostgreSQL 17** para gestionar proveedores, materiales, inventario, productos, operarios, máquinas, órdenes de producción, operaciones, inspecciones de calidad y auditoría de una empresa de confecciones.

Se levanta con **un solo comando** en Windows, macOS o Linux mediante Docker Compose. Crea las **27 tablas** y carga datos de prueba listos para los ejercicios del taller.

- 📐 Diagrama entidad-relación: [`docs/diagrama-er.md`](docs/diagrama-er.md)
- 📖 Diccionario de datos y normalización: [`docs/diccionario-datos.md`](docs/diccionario-datos.md)

---

## Contenido

- [Estructura del repositorio](#estructura-del-repositorio)
- [Requisitos](#requisitos)
- [Opción A: por consola (CLI)](#opción-a-por-consola-cli)
- [Opción B: con Docker Desktop (interfaz gráfica)](#opción-b-con-docker-desktop-interfaz-gráfica)
- [Conectarse a la base de datos](#conectarse-a-la-base-de-datos)
- [Reiniciar la base desde cero](#reiniciar-la-base-desde-cero)
- [Solución de problemas](#solución-de-problemas)

---

## Estructura del repositorio

```
textil-produccion-postgres/
├── docker-compose.yml        # PostgreSQL 17 + pgAdmin 4
├── .env.example              # Variables opcionales (usuario, clave, puertos)
├── db/
│   └── init/                 # Se ejecutan solos la primera vez, en orden
│       ├── 01_esquema.sql    # Tablas, claves, restricciones, índices y catálogos
│       └── 02_datos_prueba.sql
├── sql/                      # Aquí van los ejercicios del taller (consultas, vistas, PL/pgSQL, triggers)
├── pgadmin/servers.json      # Registra el servidor en pgAdmin automáticamente
└── docs/
    ├── diagrama-er.md        # Diagrama ER en Mermaid
    └── diccionario-datos.md
```

## Requisitos

| Sistema | Qué instalar |
|---------|--------------|
| **Windows 10/11** | [Docker Desktop](https://www.docker.com/products/docker-desktop/) con el backend **WSL 2** activado (el instalador lo ofrece) y [Git](https://git-scm.com/download/win) |
| **macOS** (Intel o Apple Silicon) | [Docker Desktop](https://www.docker.com/products/docker-desktop/) y Git (`xcode-select --install`) |
| **Linux** | Docker Engine + plugin Compose (`sudo apt install docker.io docker-compose-v2` en Ubuntu/Debian) y Git, o Docker Desktop para Linux |

Para comprobar la instalación:

```bash
docker --version
docker compose version
```

> Se usa `docker compose` (con espacio, Compose v2). Si tu sistema solo tiene el comando antiguo `docker-compose`, funciona igual cambiando el comando.

### Credenciales por defecto

| Servicio | Dato | Valor |
|----------|------|-------|
| PostgreSQL | Host / puerto (desde tu PC) | `localhost` / `5433` |
| | Base de datos | `produccion_textil` |
| | Usuario / contraseña | `textil_admin` / `textil_2026` |
| pgAdmin | URL | <http://localhost:5050> |
| | Correo / contraseña | `admin@textil.com` / `admin_2026` |

> El puerto es **5433** para no chocar con un PostgreSQL que ya tengas instalado en 5432. Para cambiar cualquier valor, copia `.env.example` como `.env` y edítalo **antes** del primer arranque.

---

## Opción A: por consola (CLI)

### 1. Clonar el repositorio

```bash
git clone https://github.com/DEIMER-PY/textil-produccion-postgres.git
cd textil-produccion-postgres
```

### 2. (Opcional) Crear el archivo `.env`

| Sistema | Comando |
|---------|---------|
| Windows (PowerShell) | `Copy-Item .env.example .env` |
| Windows (CMD) | `copy .env.example .env` |
| macOS / Linux | `cp .env.example .env` |

Si omites este paso se usan los valores por defecto de la tabla anterior.

### 3. Levantar los contenedores

```bash
docker compose up -d
```

La primera vez descarga las imágenes y ejecuta `db/init/01_esquema.sql` y `02_datos_prueba.sql`. Tarda entre 1 y 2 minutos.

> En Linux, si aparece `permission denied`, antepón `sudo` o agrega tu usuario al grupo docker: `sudo usermod -aG docker $USER` y luego cierra sesión y vuelve a entrar.

### 4. Verificar que todo quedó bien

```bash
docker compose ps
docker compose logs postgres
```

`textil_postgres` debe aparecer como **healthy** y en los logs debe verse `database system is ready to accept connections`, sin líneas `ERROR`.

Para contar las tablas creadas (debe dar **27**):

```bash
docker compose exec postgres psql -U textil_admin -d produccion_textil -c "SELECT count(*) FROM information_schema.tables WHERE table_schema = 'public';"
```

### 5. Abrir una consola SQL

```bash
docker compose exec postgres psql -U textil_admin -d produccion_textil
```

Comandos útiles dentro de `psql`: `\dt` (tablas), `\d materiales` (estructura de una tabla), `\q` (salir).

### 6. Detener

```bash
docker compose stop      # pausa los contenedores
docker compose down      # elimina los contenedores; los DATOS SE CONSERVAN en el volumen
```

---

## Opción B: con Docker Desktop (interfaz gráfica)

1. **Abre Docker Desktop** y espera a que abajo a la izquierda diga *Engine running* (verde).
2. **Descarga el proyecto:** clónalo con Git o, en GitHub, usa **Code → Download ZIP** y descomprímelo.
3. **Arráncalo una vez.** Docker Desktop no tiene un botón para abrir un `docker-compose.yml`, así que el primer arranque se hace de una de estas formas:
   - **Terminal integrada de Docker Desktop:** pulsa el ícono **Terminal** (abajo a la derecha), ve a la carpeta del proyecto con `cd` y ejecuta `docker compose up -d`.
   - **VS Code:** abre la carpeta, instala la extensión *Container Tools* (o *Docker*), haz clic derecho sobre `docker-compose.yml` y elige **Compose Up**.
   - **Explorador de archivos:** en Windows, haz clic derecho dentro de la carpeta y elige *Abrir en Terminal*; en macOS, *Servicios → Nueva terminal en la carpeta*. Luego ejecuta `docker compose up -d`.
4. **Gestiónalo desde la interfaz.** En la pestaña **Containers** aparece el grupo **textil-produccion** con `textil_postgres` y `textil_pgadmin`. Desde ahí puedes:
   - ▶️ / ⏹️ iniciar o detener todo el grupo, sin volver a usar la terminal;
   - ver los **Logs** de cada contenedor;
   - abrir la pestaña **Exec** de `textil_postgres` y escribir `psql -U textil_admin -d produccion_textil`;
   - hacer clic en el puerto `5050:80` de `textil_pgadmin` para abrir pgAdmin en el navegador.
5. **Para borrar los datos**, elimina el grupo en **Containers** y luego, en la pestaña **Volumes**, elimina `textil-produccion_pgdata`.

---

## Conectarse a la base de datos

### pgAdmin (incluido)

1. Entra a <http://localhost:5050>. No pide inicio de sesión porque está en modo escritorio.
2. En el panel izquierdo abre **Taller → Producción Textil (Docker)**.
3. Escribe la contraseña `textil_2026` y marca *Save password*.
4. Para escribir SQL, ve a **Databases → produccion_textil**, haz clic derecho y elige **Query Tool**.

> Dentro de pgAdmin el host es `postgres` y el puerto `5432`, porque se conecta por la red interna de Docker. Desde tu PC, usa `localhost:5433`.

### DBeaver, DataGrip, VS Code u otro cliente

| Campo | Valor |
|-------|-------|
| Host | `localhost` |
| Puerto | `5433` |
| Base de datos | `produccion_textil` |
| Usuario | `textil_admin` |
| Contraseña | `textil_2026` |

### Compartir con un compañero

Tu compañero solo necesita clonar el repositorio y ejecutar `docker compose up -d`: obtendrá exactamente la misma base con los mismos datos. Para que se conecte a **tu** contenedor desde otro PC de la misma red, debe usar tu IP local (por ejemplo `192.168.1.20:5433`) y tu firewall debe permitir ese puerto.

---

## Reiniciar la base desde cero

Los scripts de `db/init/` **solo se ejecutan cuando el volumen está vacío**. Si cambias el esquema o los datos de prueba, debes borrar el volumen:

```bash
docker compose down -v
docker compose up -d
```

⚠️ `-v` elimina todos los datos guardados en la base.

---

## Solución de problemas

| Problema | Solución |
|----------|----------|
| `port is already allocated` / `address already in use` | Otro programa usa el puerto 5433 o 5050. Cambia `POSTGRES_PORT` o `PGADMIN_PORT` en `.env` y vuelve a ejecutar `docker compose up -d`. |
| Las tablas no aparecen o cambié un `.sql` y no se aplicó | El volumen ya existía. Ejecuta `docker compose down -v` y luego `docker compose up -d`. |
| Windows: `WSL 2 installation is incomplete` | En PowerShell como administrador ejecuta `wsl --install`, reinicia el equipo y abre Docker Desktop otra vez. |
| Windows: errores raros de sintaxis en los scripts | Git pudo convertir los saltos de línea a CRLF. El archivo `.gitattributes` lo evita, pero si ocurre ejecuta `git config core.autocrlf false`, vuelve a clonar y reinicia con `down -v`. |
| macOS Apple Silicon (M1/M2/M3/M4) | No requiere cambios: `postgres:17` y `dpage/pgadmin4` publican imágenes `arm64`. |
| Linux: `permission denied ... docker.sock` | Usa `sudo` o agrega tu usuario al grupo `docker` (paso 3 de la opción A). |
| pgAdmin no muestra el servidor | El archivo `servers.json` solo se importa la primera vez. Ejecuta `docker compose down -v`, o registra el servidor a mano con host `postgres` y puerto `5432`. |
| Los acentos se ven mal en `psql` de Windows | Ejecuta `chcp 65001` en la consola antes de conectarte, o usa pgAdmin o DBeaver. |

---

**Autor:** Deimer Jose Caro Silvera · DC PROCODE · Campuslands (J2)
