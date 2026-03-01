#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_DIR=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
STACK_DIR="$REPO_DIR/docker/strapi"
COMPOSE_FILE="$STACK_DIR/docker-compose.yml"
ENV_FILE="$STACK_DIR/.env"
ENV_EXAMPLE="$STACK_DIR/.env.example"

ACTION="${1:-up}"

if ! command -v docker >/dev/null 2>&1; then
  echo "Error: Docker no esta instalado o no esta en PATH."
  exit 1
fi

if ! docker compose version >/dev/null 2>&1; then
  echo "Error: Docker Compose plugin no disponible (docker compose)."
  exit 1
fi

if [ ! -d "$STACK_DIR" ]; then
  echo "Error: no existe $STACK_DIR"
  exit 1
fi

mkdir -p "$STACK_DIR/app"

if [ ! -f "$ENV_FILE" ]; then
  if [ -f "$ENV_EXAMPLE" ]; then
    cp "$ENV_EXAMPLE" "$ENV_FILE"
    echo "Se creo $ENV_FILE desde .env.example."
    echo "Revisa secretos antes de usar en entornos reales."
  else
    echo "Error: falta $ENV_FILE y $ENV_EXAMPLE"
    exit 1
  fi
fi

# Carga variables locales para mostrar URLs/puertos reales configurados.
set -a
. "$ENV_FILE"
set +a

compose() {
  docker compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE" "$@"
}

case "$ACTION" in
  up)
    echo "Validando configuracion..."
    compose config >/dev/null
    echo "Levantando Strapi + PostgreSQL..."
    compose up -d
    echo "Estado actual:"
    compose ps
    echo ""
    echo "Acceso:"
    echo "- Strapi Admin: http://localhost:${STRAPI_PORT:-1337}/admin"
    echo "- API base:     http://localhost:${STRAPI_PORT:-1337}/api"
    echo ""
    echo "Primera vez: crea el usuario administrador desde la UI."
    echo "Logs: ./scripts/up-strapi.sh logs"
    ;;
  down)
    compose down
    ;;
  restart)
    compose restart
    ;;
  ps)
    compose ps
    ;;
  logs)
    compose logs -f --tail=100
    ;;
  config)
    compose config
    ;;
  reset)
    echo "Deteniendo y eliminando stack + volumen de BD..."
    compose down -v
    echo "Reset completado. La carpeta docker/strapi/app se conserva."
    ;;
  *)
    echo "Uso: $0 {up|down|restart|ps|logs|config|reset}"
    exit 1
    ;;
esac
