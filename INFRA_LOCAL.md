# Infra Local (n8n + Evolution API)

## Archivos
- `docker-compose.yml`
- `.env.example` (copiar a `.env`)
- `docker/postgres/init/01-init-multiple-dbs.sh`

## Inicio rápido
1. Variables listas:
   - Ya existe `.env` con valores locales válidos de arranque.
2. Edita secretos en `.env` (recomendado antes de uso real):
   - `N8N_ENCRYPTION_KEY`
   - `EVOLUTION_API_KEY`
   - passwords de Postgres
3. Levanta servicios con script:
   - `sh ./scripts/up-local.sh`
4. Alternativa manual:
   - `docker compose --env-file .env up -d`
5. Verifica:
   - n8n: `http://localhost:5678`
   - Evolution API: `http://localhost:8080`

## Notas
- `n8n` queda en `regular` mode por defecto para mantener 4 servicios.
- Si luego activas `N8N_EXECUTIONS_MODE=queue`, necesitarás agregar un servicio `n8n-worker`.
- `postgres` y `redis` están expuestos para depuración local; en VPS no se recomienda exponerlos públicamente.
- Si el QR no aparece en Evolution Manager y la instancia queda en `connecting`, actualiza en `.env`:
  - `EVOLUTION_CONFIG_SESSION_PHONE_VERSION`
  - `EVOLUTION_WEB_VERSION`
  con la versión actual de WhatsApp Web (mismo valor en ambas) y reinicia `evolution-api`.
- Imagen recomendada actual (si la antigua `atendai/*` falla con QR): `evoapicloud/evolution-api:v2.3.6`.
