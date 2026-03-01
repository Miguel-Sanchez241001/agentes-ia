#!/usr/bin/env sh
set -eu

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
STACK_DIR="$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)"
ENV_FILE="$STACK_DIR/.env"
ENV_EXAMPLE="$STACK_DIR/.env.example"

if ! command -v docker >/dev/null 2>&1; then
  echo "Error: Docker no está instalado o no está en PATH." >&2
  exit 1
fi

if ! docker compose version >/dev/null 2>&1; then
  echo "Error: falta el plugin 'docker compose'." >&2
  exit 1
fi

if [ ! -f "$ENV_FILE" ]; then
  if [ -f "$ENV_EXAMPLE" ]; then
    cp "$ENV_EXAMPLE" "$ENV_FILE"
    echo "Se creó $ENV_FILE desde .env.example"
    echo "Edita los puertos/imagenes si necesitas antes de exponerlo a Internet."
  else
    echo "Error: no existe $ENV_FILE ni $ENV_EXAMPLE" >&2
    exit 1
  fi
fi

echo "Levantando Portainer + Dozzle..."
docker compose --env-file "$ENV_FILE" -f "$STACK_DIR/docker-compose.yml" up -d

echo ""
echo "Stack levantado."
echo "Revisa puertos definidos en: $ENV_FILE"
echo "Portainer HTTPS: https://<IP-SERVIDOR>:9443 (o el puerto configurado)"
echo "Dozzle logs:     http://<IP-SERVIDOR>:8088 (o el puerto configurado)"

