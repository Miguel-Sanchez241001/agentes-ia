# Strapi 4 en Docker (PostgreSQL)

Stack local para levantar **Strapi v4** en Docker con **PostgreSQL** como base de datos por defecto.

## Importante (imagen Docker)

El error `pull access denied for strapi/strapi` ocurre porque **`strapi/strapi` no es una imagen oficial vigente para Strapi v4** (el repo historico `strapi/strapi-docker` quedo enfocado en v3 y fue archivado).

Este stack usa por defecto una imagen comunitaria mantenida para v4:

- `vshadbolt/strapi:latest-v4`

Si prefieres fijar una version especifica, cambia `STRAPI_IMAGE` en `docker/strapi/.env`.

### Error comun: `exec: develop: not found`

Si aparece:

```txt
/usr/local/bin/docker-entrypoint.sh: ... exec: develop: not found
```

la causa normal es un `command: ["develop"]` en `docker-compose`.

Con esta imagen, el arranque se decide con `NODE_ENV`:

- `development` -> ejecuta `strapi develop`
- `production` -> ejecuta `strapi start`

Por eso este stack **no** fuerza `command: develop`.

## Que incluye

- `docker-compose.yml`: contenedor de `strapi` + `postgres`
- `.env.example`: variables configurables (puertos, DB, secretos)
- `../../scripts/up-strapi.sh`: script de arranque/operacion
- `app/`: carpeta persistente del proyecto Strapi (codigo, uploads, plugins)

## Requisitos

- Docker Desktop (o Docker Engine)
- Docker Compose plugin (`docker compose`)

## Inicio rapido

Desde la raiz del repo:

```sh
./scripts/up-strapi.sh up
```

En Windows PowerShell (si no ejecutas `.sh` directo):

```powershell
sh .\scripts\up-strapi.sh up
```

El script:

1. Crea `docker/strapi/.env` desde `.env.example` (si no existe)
2. Valida el `docker-compose`
3. Levanta Strapi + PostgreSQL
4. Muestra URLs de acceso

Si ya habias creado `docker/strapi/.env` antes de esta correccion, actualiza:

```env
STRAPI_IMAGE=vshadbolt/strapi:latest-v4
```

## Acceso al CMS

- Admin UI: `http://localhost:1337/admin`
- API REST base: `http://localhost:1337/api`

### Primer ingreso

En el primer arranque, Strapi pedira crear el **usuario administrador** desde la interfaz web (`/admin`).

### Por que aparecen archivos en `docker/strapi/app`

Es **normal**. Este stack monta un volumen bind:

- Host: `docker/strapi/app`
- Contenedor: `/srv/app`

Cuando la imagen detecta que `/srv/app` esta vacio, crea automaticamente un proyecto Strapi nuevo dentro de esa ruta. Por eso ves archivos como:

- `package.json`
- `config/`, `src/`, `public/`
- `.env`, `.gitignore`

Eso **no es un error**; es tu proyecto Strapi persistido en tu disco.

### Sobre `node_modules`

Ahora el compose monta `node_modules` en un **volumen Docker** separado para no mezclar dependencias del contenedor con archivos de tu host.

Si ya se creo `docker/strapi/app/node_modules`, puedes borrarlo manualmente (con el stack detenido) y dejar que Docker use el volumen.

## Comandos comunes

Usa el script:

```sh
./scripts/up-strapi.sh up
./scripts/up-strapi.sh ps
./scripts/up-strapi.sh logs
./scripts/up-strapi.sh down
./scripts/up-strapi.sh restart
./scripts/up-strapi.sh reset
```

### Que hace `reset`

- Baja contenedores
- Elimina volumen de PostgreSQL (pierdes data de BD)
- Conserva `docker/strapi/app` (codigo/config/uploads)

## Uso comun del CMS (Strapi)

## 1) Crear modelos de contenido

En `Content-Type Builder` puedes crear:

- `Collection Type`: listas (ej. `posts`, `productos`, `faq`)
- `Single Type`: una sola entidad (ej. `home`, `about`, `settings`)

Campos comunes:

- `Text`, `Rich text`, `Number`, `Boolean`
- `Date`, `DateTime`
- `Media` (imagenes/archivos)
- `Relation` (1-1, 1-N, N-N)
- `Component` y `Dynamic Zone` (contenido flexible)

## 2) Crear y publicar contenido

En `Content Manager`:

- creas registros
- guardas borradores
- publicas (si el tipo tiene `Draft & Publish`)

## 3) Exponer APIs

Strapi genera endpoints REST automaticamente.

Ejemplo (si creas `posts`):

- `GET /api/posts`
- `GET /api/posts/:id`

### Permisos (muy importante)

Por defecto, el rol `Public` suele no tener permisos.

Configuralo en:

- `Settings` -> `Users & Permissions Plugin` -> `Roles` -> `Public` / `Authenticated`

Activa solo lo necesario (`find`, `findOne`, etc.).

## 4) Tokens para integracion (Next.js / React)

Opciones recomendadas:

- `Public role` con permisos limitados (contenido publico)
- `API Tokens` para integraciones server-to-server (SSR, cron, backend)

Ruta:

- `Settings` -> `API Tokens`

## 5) Libreria multimedia

`Media Library` permite subir imagenes/archivos.

Uso comun:

- logos
- imagenes de blog/producto
- PDFs y adjuntos

En local, los uploads quedan persistidos dentro de `docker/strapi/app`.

## Consumo desde Next.js / React (REST)

Ejemplo basico:

```ts
const res = await fetch("http://localhost:1337/api/posts?populate=*");
const data = await res.json();
```

Notas:

- `populate=*` trae relaciones/media (segun necesidad)
- en frontend productivo, usa `NEXT_PUBLIC_CMS_URL`
- si el consumo es server-side, considera token de API

## GraphQL (opcional)

Strapi puede exponer GraphQL instalando el plugin oficial:

- `@strapi/plugin-graphql`

Luego tendras endpoint tipo:

- `/graphql`

Recomendado si tu frontend necesita consultas mas selectivas; para sitios simples, REST suele ser suficiente.

## Configuraciones principales (`docker/strapi/.env`)

## Puertos

- `STRAPI_PORT`: puerto local del CMS (default `1337`)
- `STRAPI_DB_PORT`: puerto local de PostgreSQL (default `5433`)

## Base de datos

- `STRAPI_DATABASE_NAME`
- `STRAPI_DATABASE_USERNAME`
- `STRAPI_DATABASE_PASSWORD`
- `STRAPI_DATABASE_SSL`

## Secretos de Strapi (obligatorios)

- `STRAPI_APP_KEYS`
- `STRAPI_API_TOKEN_SALT`
- `STRAPI_ADMIN_JWT_SECRET`
- `STRAPI_JWT_SECRET`
- `STRAPI_TRANSFER_TOKEN_SALT`

Para produccion, usa valores largos/aleatorios y no reutilices los de ejemplo.

## Modos y runtime

- `STRAPI_IMAGE` imagen del contenedor (default `vshadbolt/strapi:latest-v4`)
- `STRAPI_NODE_ENV=development` para local
- `STRAPI_TELEMETRY_DISABLED=true` para desactivar telemetria

## Variables extra soportadas por la imagen (opcionales)

La imagen `vshadbolt/strapi` soporta varias variables utiles para bootstrap/config:

- `ADMIN_URL`
- `PUBLIC_URL`
- `IMG_ORIGIN`
- `CORS_ORIGIN`
- `BUILD` (forzar rebuild despues de cambios en `config/`)
- `ENABLE_VITE_ALLOWED_HOSTS` (util si pones Strapi detras de proxy en dev)

## Cambiar motor de BD (MySQL / SQLite)

Este stack viene listo con **PostgreSQL** porque es la opcion mas estable para equipos y entornos reales.

### MySQL (alternativa)

Cambios requeridos:

1. Reemplazar servicio `strapi-db` por imagen `mysql:8`
2. Ajustar variables de entorno en Strapi:
   - `DATABASE_CLIENT=mysql`
   - host/puerto/usuario/password/nombre
3. Agregar variables propias de MySQL (`MYSQL_DATABASE`, `MYSQL_USER`, etc.)

### SQLite (solo demos / desarrollo muy simple)

Opciones:

- usar Strapi con SQLite sin contenedor de BD (solo contenedor `strapi`)
- persistir archivo SQLite dentro de `docker/strapi/app`

Pros:

- setup rapido
- menos consumo

Contras:

- no recomendado para concurrencia/produccion
- menos flexible para backups y migraciones en equipo

## Configuraciones recomendadas del CMS (primeras)

## Seguridad / acceso

- Revisar rol `Public` y cerrar endpoints no usados
- Crear `API Token` de solo lectura para frontend
- Cambiar secretos por valores fuertes

## Contenido

- Activar `Draft & Publish` en colecciones editoriales (blog, noticias)
- Usar `Single Type` para homepage/config global
- Usar `Components` para bloques reutilizables (CTA, hero, banners)

## Integracion frontend

- Definir una URL unica del CMS en variable de entorno del frontend
- Acordar naming consistente para content-types (`posts`, `pages`, `faq-items`)
- Versionar cambios de estructura de contenido con cuidado (impacta al frontend)

## Produccion (resumen)

Para pasar a produccion, normalmente debes agregar:

- reverse proxy (`nginx`/`traefik`)
- HTTPS
- `command: start` (no `develop`)
- proveedor de uploads externo (S3 compatible)
- backups de BD
- correo SMTP (recuperacion/invitaciones)

## Guias recomendadas (oficiales y referencia)

- Strapi v4 Docker docs (mantenimiento v4): `https://docs-v4.strapi.io/dev-docs/installation/docker`
- Strapi docs actuales Docker (v5, conceptos siguen siendo utiles): `https://docs.strapi.io/cms/installation/docker`
- Repo `strapi/strapi-docker` (historico, v3): `https://github.com/strapi/strapi-docker`

Nota: la documentacion oficial de Strapi **no publica imagen oficial**; normalmente propone **construir tu propia imagen** desde un proyecto Strapi existente con `Dockerfile` + `docker-compose`.

## Troubleshooting rapido

## El puerto 1337 esta ocupado

Cambia `STRAPI_PORT` en `docker/strapi/.env` (ej. `1338`).

## El puerto 5433 esta ocupado

Cambia `STRAPI_DB_PORT` en `docker/strapi/.env`.

## Strapi no inicia despues de cambios grandes

Prueba:

```sh
./scripts/up-strapi.sh logs
./scripts/up-strapi.sh restart
```

Si necesitas reiniciar base de datos local:

```sh
./scripts/up-strapi.sh reset
```

## Logs de `npm warn` al crear el proyecto

Mensajes como estos durante el primer arranque:

- `No project found at /srv/app. Creating a new Strapi project ...`
- `npm warn exec ... create-strapi-app@4.26.1`
- `npm warn deprecated tar@...`

son comunes en el bootstrap inicial y **no implican fallo** por si mismos.

## `bash: evisa: command not found` / `Unknown command: "warn"`

Eso no viene de Strapi. Ocurre cuando se pega texto normal/logs dentro de la terminal y el shell intenta ejecutarlo como comandos (`evisa`, `No`, `npm warn`, etc.).
