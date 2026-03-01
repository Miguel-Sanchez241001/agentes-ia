#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_DIR=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)

cd "$REPO_DIR"

if ! command -v docker >/dev/null 2>&1; then
  echo "Error: Docker no esta instalado o no esta en PATH."
  exit 1
fi

if ! docker compose version >/dev/null 2>&1; then
  echo "Error: Docker Compose plugin no disponible (docker compose)."
  exit 1
fi

if [ ! -f ".env" ]; then
  if [ -f ".env.example" ]; then
    cp .env.example .env
    echo "Se creo .env desde .env.example. Edita secretos y vuelve a ejecutar."
  else
    echo "Error: no existe .env ni .env.example en $REPO_DIR"
  fi
  exit 1
fi

echo "Validando docker compose..."
docker compose --env-file .env config >/dev/null

echo "Levantando servicios..."
docker compose --env-file .env up -d

echo "Estado actual:"
docker compose --env-file .env ps

echo ""
echo "URLs locales:"
echo "- n8n: http://localhost:${N8N_PORT:-5678}"
echo "- Evolution API: http://localhost:${EVOLUTION_API_PORT:-8080}"
echo ""
echo "Tip: revisa logs con: docker compose --env-file .env logs -f --tail=100"

