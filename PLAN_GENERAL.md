# Plan General - Infraestructura de Agentes y Automatizaciones

## Objetivo General
Montar una base local reproducible con Docker Compose para automatizaciones con `n8n` + `Evolution API`, preparada para migrarse luego a un VPS con mínimos cambios.

## Plan 1 (Alta) - Docker Compose base local

### Objetivo
Levantar en una misma red Docker:
- `n8n`
- `Evolution API`
- `PostgreSQL` (recomendado: **1 instancia** con **2 bases separadas**: `n8n` y `evolution`)
- `Redis` (compartido para cache/cola, con separación por DB/prefijos)

### Arquitectura propuesta (local)
- Red única: `automation_net`
- Servicios:
  - `postgres` (una instancia, dos DBs)
  - `redis` (una instancia)
  - `n8n`
  - `evolution-api`
- Volúmenes persistentes:
  - `postgres_data`
  - `redis_data`
  - `n8n_data`
  - `evolution_instances`

### Decisiones técnicas (importantes)
- `PostgreSQL`: se puede compartir en una sola instancia, pero usar **DB y usuario separados** por servicio.
- `Redis`: se puede compartir.
  - `n8n` (si usas `queue mode`) usa Redis para cola.
  - `Evolution API` usa Redis para cache.
  - Separar con `QUEUE_BULL_REDIS_DB` (n8n) y `CACHE_REDIS_URI=redis://redis:6379/6` + `CACHE_REDIS_PREFIX_KEY` (Evolution).
- Todos los contenedores deben comunicarse por nombre de servicio (`postgres`, `redis`, `evolution-api`, `n8n`) dentro de la misma red.

### Configuración a investigar/aplicar en el compose (checklist)
- `n8n` + Postgres:
  - `DB_TYPE=postgresdb`
  - `DB_POSTGRESDB_HOST=postgres`
  - `DB_POSTGRESDB_PORT=5432`
  - `DB_POSTGRESDB_DATABASE`, `DB_POSTGRESDB_USER`, `DB_POSTGRESDB_PASSWORD`
  - `DB_POSTGRESDB_SCHEMA=public`
- `n8n` base local:
  - `N8N_ENFORCE_SETTINGS_FILE_PERMISSIONS=true`
  - `N8N_RUNNERS_ENABLED=true`
  - `TZ` y `GENERIC_TIMEZONE`
- `n8n` (si usamos colas):
  - `EXECUTIONS_MODE=queue`
  - `QUEUE_BULL_REDIS_HOST=redis`
  - `QUEUE_BULL_REDIS_PORT=6379`
  - `QUEUE_BULL_REDIS_DB=0`
- `Evolution API`:
  - `SERVER_TYPE=http`
  - `SERVER_PORT=8080`
  - `SERVER_URL=http://localhost:8080` (local; cambiar en VPS)
  - `DATABASE_ENABLED=true`
  - `DATABASE_PROVIDER=postgresql`
  - `DATABASE_CONNECTION_URI=postgresql://...@postgres:5432/evolution?schema=public`
  - `DATABASE_CONNECTION_CLIENT_NAME=<id-instalacion>`
  - `CACHE_REDIS_ENABLED=true`
  - `CACHE_REDIS_URI=redis://redis:6379/6`
  - `CACHE_REDIS_PREFIX_KEY=evolution`
  - `CACHE_LOCAL_ENABLED=false`
  - `AUTHENTICATION_API_KEY=<secret>`

### Tareas
1. [x] Crear `docker-compose.yml` con 4 servicios y red compartida.
2. [x] Crear `.env.example` con variables mínimas (sin secretos reales).
3. [x] Crear script/init para generar DBs y usuarios (`n8n`, `evolution`) en `postgres`.
4. [x] Agregar healthchecks (`postgres`, `redis`) y `depends_on` con condición saludable.
5. [x] Probar conectividad interna (`n8n -> evolution-api`, ambos -> postgres/redis).
6. [x] Documentar arranque local (`docker compose up -d`) y troubleshooting básico.

### Preparación para migrar a VPS (detalle requerido)
- Mantener puertos internos fijos y exponer solo `n8n`/`evolution-api`.
- En VPS con reverse proxy (Nginx/Traefik):
  - `n8n`: definir `WEBHOOK_URL`, `N8N_PROXY_HOPS=1`, y ajustar `N8N_HOST` / `N8N_PROTOCOL` / `N8N_EDITOR_BASE_URL`.
  - `Evolution API`: cambiar `SERVER_URL` al dominio público HTTPS.
- Usar versiones fijas de imágenes (evitar `latest`).
- Mover secretos a `.env`/Docker secrets.
- Planear backups de `postgres` y volúmenes de `n8n`/Evolution.

### Riesgos / Notas
- Si `n8n` no usa `queue mode`, Redis no es obligatorio para n8n (sí puede seguir usándose para Evolution).
- Para webhooks en local, algunas integraciones requerirán túnel o URL pública temporal.
- En VPS, `postgres` y `redis` idealmente sin exposición pública.

### Estado
- `Completado` (stack local levantado y validado con logs y checks básicos)

## Próximos planes (por completar)
- Plan 2: [pendiente de tu siguiente bloque]
- Plan 3: [pendiente]

## Referencias técnicas (investigación)
- n8n Docker: https://docs.n8n.io/hosting/installation/docker/
- n8n variables (Deployment): https://docs.n8n.io/hosting/configuration/environment-variables/deployment/
- n8n variables (Database): https://docs.n8n.io/hosting/configuration/environment-variables/database/
- n8n variables (Queue mode): https://docs.n8n.io/hosting/configuration/environment-variables/queue-mode/
- n8n webhooks con reverse proxy: https://docs.n8n.io/hosting/configuration/configuration-examples/webhook-url/
- Evolution API (Database): https://doc.evolution-api.com/v2/en/requirements/database
- Evolution API (Redis): https://doc.evolution-api.com/v2/en/requirements/redis
- Evolution API (Env vars): https://doc.evolution-api.com/v2/en/env
