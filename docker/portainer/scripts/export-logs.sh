#!/usr/bin/env sh
set -eu

if [ "${1:-}" = "" ]; then
  echo "Uso: $0 <contenedor> [directorio_salida] [tail_lineas|all] [gzip]" >&2
  exit 1
fi

CONTAINER="$1"
OUT_DIR="${2:-./exports}"
TAIL_LINES="${3:-all}"
COMPRESS="${4:-}"

if ! command -v docker >/dev/null 2>&1; then
  echo "Error: docker no está instalado o no está en PATH" >&2
  exit 1
fi

CID="$(docker ps -a --format '{{.ID}} {{.Names}}' | awk -v q="$CONTAINER" '$1==q || $2==q {print $1; exit}')"
if [ -z "${CID:-}" ]; then
  echo "Error: no se encontró contenedor '$CONTAINER'" >&2
  exit 1
fi

CNAME="$(docker inspect -f '{{.Name}}' "$CID" 2>/dev/null | sed 's#^/##')"
TS="$(date +%Y%m%d_%H%M%S)"

mkdir -p "$OUT_DIR"

BASE_FILE="${OUT_DIR}/${CNAME}_${CID}_${TS}.log"

if [ "$TAIL_LINES" = "all" ]; then
  docker logs "$CID" > "$BASE_FILE" 2>&1
else
  docker logs --tail "$TAIL_LINES" "$CID" > "$BASE_FILE" 2>&1
fi

if [ "$COMPRESS" = "gzip" ]; then
  if command -v gzip >/dev/null 2>&1; then
    gzip -f "$BASE_FILE"
    echo "OK: ${BASE_FILE}.gz"
  else
    echo "Aviso: gzip no está instalado. Archivo generado sin compresión: $BASE_FILE" >&2
    echo "OK: $BASE_FILE"
  fi
else
  echo "OK: $BASE_FILE"
fi

