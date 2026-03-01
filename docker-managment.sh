#!/usr/bin/env bash
set -Eeuo pipefail

# =========================
# Docker Menu Manager v2.1 (FIXED)
# - Selector no contamina stdout (UI -> stderr, CID -> stdout)
# - Ctrl+C sale SOLO de subtarea (logs/stats/exec) y vuelve al menú
# - SAFE/DEV mode
# =========================

# -------- Config --------
MODE="${DOCKER_MENU_MODE:-SAFE}"          # SAFE | DEV
EXPORT_DIR_DEFAULT="${HOME}/docker-logs"
EDITOR_CMD="${EDITOR:-nano}"
TAIL_DEFAULT=200

# -------- Colors --------
if [[ -t 1 ]]; then
  RED=$'\033[0;31m'
  GRN=$'\033[0;32m'
  YEL=$'\033[0;33m'
  BLU=$'\033[0;34m'
  MAG=$'\033[0;35m'
  CYA=$'\033[0;36m'
  BOLD=$'\033[1m'
  RST=$'\033[0m'
else
  RED=""; GRN=""; YEL=""; BLU=""; MAG=""; CYA=""; BOLD=""; RST=""
fi

# -------- Helpers --------
pause() { read -r -p $'\nPresiona ENTER para continuar...' _; }

hr() {
  local w
  w="$(tput cols 2>/dev/null || echo 140)"
  printf '%*s\n' "$w" '' | tr ' ' '-'
}

ok()   { echo "${GRN}✅${RST} $*"; }
warn() { echo "${YEL}⚠️${RST}  $*" >&2; }
err()  { echo "${RED}❌${RST} $*" >&2; }

banner() {
  clear || true
  echo "${BOLD}${CYA}🐳 Docker Menu Manager v2.1${RST}  |  Mode: ${BOLD}${MODE}${RST}"
  hr
}

require_docker() {
  if ! command -v docker >/dev/null 2>&1; then
    err "Docker no está instalado o no está en PATH."
    exit 1
  fi
  if ! docker info >/dev/null 2>&1; then
    err "No puedo conectar con Docker. ¿Daemon apagado o permisos?"
    echo "Tip Linux: sudo usermod -aG docker \$USER && newgrp docker"
    exit 1
  fi
}

read_choice() {
  local prompt="$1"
  local choice
  read -r -p "$prompt" choice
  echo "${choice}"
}

confirm() {
  local msg="$1"
  local c
  read -r -p "$msg (y/N): " c
  [[ "${c,,}" == "y" || "${c,,}" == "yes" ]]
}

is_safe_mode() {
  [[ "${MODE^^}" == "SAFE" || "${MODE^^}" == "PROD" ]]
}

guard_destructive() {
  local action="$1"
  if is_safe_mode; then
    warn "Acción bloqueada en modo SAFE: ${action}"
    warn "Si realmente lo necesitas: DOCKER_MENU_MODE=DEV ./docker-menu-v2.sh"
    pause
    return 1
  fi
  return 0
}

# Safe interactive runner:
# - Evita que Ctrl+C mate el menú
# - No rompe por set -e si el comando retorna 130 (SIGINT)
run_interactive() {
  local prev_trap
  prev_trap="$(trap -p INT || true)"

  # Ignorar Ctrl+C SOLO mientras corre la subtarea
  trap '' INT

  set +e
  "$@"
  local rc=$?
  set -e

  # Restaurar trap previo
  if [[ -n "$prev_trap" ]]; then
    eval "$prev_trap"
  else
    trap - INT
  fi

  # 130 = Ctrl+C en el hijo (salida normal en interactivos)
  if [[ $rc -ne 0 && $rc -ne 130 ]]; then
    warn "Comando terminó con error rc=$rc"
  fi

  return 0
}

# -------- Container selection (FIXED stdout/stderr) --------
list_containers_numbered() {
  docker ps -a --format '{{.ID}}|{{.Names}}|{{.Image}}|{{.Status}}|{{.Ports}}' \
  | nl -w2 -s') '
}

container_id_by_number() {
  local n="$1"
  docker ps -a --format '{{.ID}}' | sed -n "${n}p"
}

container_id_by_name_or_id() {
  local x="$1"
  docker ps -a --format '{{.ID}} {{.Names}}' \
    | awk -v q="$x" 'tolower($0) ~ tolower(q) {print $1; exit}'
}

search_containers() {
  local q="$1"
  hr >&2
  echo "${BOLD}Resultados para:${RST} ${CYA}${q}${RST}" >&2
  docker ps -a --format "table {{.ID}}\t{{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}" \
    | (grep -i -- "$q" || true) >&2
  hr >&2
}

pick_container_flow() {
  # IMPORTANTE:
  # - Todo lo visual va a STDERR
  # - SOLO el CID va a STDOUT (echo "$cid")
  hr >&2
  echo "${BOLD}Selecciona contenedor${RST}" >&2
  echo "Puedes:" >&2
  echo " - Elegir por número" >&2
  echo " - O escribir parte del nombre/id (búsqueda)" >&2
  hr >&2

  list_containers_numbered >&2
  echo >&2

  local in
  in="$(read_choice "Número o texto (enter para cancelar): ")"
  [[ -z "$in" ]] && echo "" && return 0

  if [[ "$in" =~ ^[0-9]+$ ]]; then
    local cid
    cid="$(container_id_by_number "$in" || true)"
    echo "${cid:-}"
    return 0
  fi

  search_containers "$in"
  local cid2
  cid2="$(container_id_by_name_or_id "$in" || true)"
  echo "${cid2:-}"
}

# -------- Compose tips --------
compose_tip() {
  hr
  echo "${BOLD}Docker Compose (tips)${RST}"
  cat <<'TXT'
- Levantar:   docker compose up -d
- Bajar:      docker compose down
- Logs:       docker compose logs -f --tail 200
- Rebuild:    docker compose up -d --build
TXT
  hr
  pause
}

# -------- Actions --------
list_all() {
  hr
  docker ps -a --format "table {{.ID}}\t{{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}"
  hr
  pause
}

list_running() {
  hr
  docker ps --format "table {{.ID}}\t{{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}"
  hr
  pause
}

stats_live() {
  hr
  echo "${BOLD}STATS${RST} (Ctrl+C vuelve al menú)"
  hr
  run_interactive docker stats
  ok "Regresando al menú..."
  pause
}

container_logs_follow() {
  local cid
  cid="$(pick_container_flow)"
  if [[ -z "$cid" ]]; then
    warn "Cancelado."
    pause
    return
  fi

  local lines
  lines="$(read_choice "¿Cuántas líneas? (default ${TAIL_DEFAULT}): ")"
  lines="${lines:-$TAIL_DEFAULT}"

  # cap razonable
  if [[ "$lines" =~ ^[0-9]+$ ]] && [[ "$lines" -gt 5000 ]]; then
    warn "Líneas muy altas ($lines). Limito a 5000."
    lines=5000
  fi

  hr
  echo "${BOLD}Logs (follow)${RST} | ${CYA}${cid}${RST} (Ctrl+C vuelve al menú)"
  hr
  run_interactive docker logs --tail "$lines" -f "$cid"
  ok "Regresando al menú..."
  pause
}

container_logs_export() {
  local cid
  cid="$(pick_container_flow)"
  if [[ -z "$cid" ]]; then
    warn "Cancelado."
    pause
    return
  fi

  local cname
  cname="$(docker inspect -f '{{.Name}}' "$cid" 2>/dev/null | sed 's#^/##' || true)"
  cname="${cname:-container}"

  local dir
  dir="$(read_choice "Directorio destino (default ${EXPORT_DIR_DEFAULT}): ")"
  dir="${dir:-$EXPORT_DIR_DEFAULT}"
  mkdir -p "$dir"

  local compress
  compress="$(read_choice "¿Comprimir .gz? (y/N): ")"

  local ts base file
  ts="$(date +'%Y%m%d_%H%M%S')"
  base="${dir}/${cname}_${cid}_${ts}.log"

  if [[ "${compress,,}" == "y" || "${compress,,}" == "yes" ]]; then
    file="${base}.gz"
    hr
    echo "Exportando logs comprimidos a: ${file}"
    if command -v gzip >/dev/null 2>&1; then
      docker logs "$cid" | gzip -c > "$file"
      ok "Listo."
    else
      warn "gzip no está disponible. Exporto sin comprimir."
      docker logs "$cid" > "$base"
      ok "Listo: $base"
    fi
  else
    file="$base"
    hr
    echo "Exportando logs a: ${file}"
    docker logs "$cid" > "$file"
    ok "Listo."
  fi
  pause
}

container_exec_shell() {
  local cid
  cid="$(pick_container_flow)"
  if [[ -z "$cid" ]]; then
    warn "Cancelado."
    pause
    return
  fi

  hr
  echo "${BOLD}Entrando al contenedor${RST} ${CYA}${cid}${RST} (exit para salir)"
  hr

  if docker exec "$cid" bash -lc 'exit' >/dev/null 2>&1; then
    run_interactive docker exec -it "$cid" bash
  else
    run_interactive docker exec -it "$cid" sh
  fi

  ok "Regresando al menú..."
  pause
}

container_start_stop_restart() {
  local cid
  cid="$(pick_container_flow)"
  if [[ -z "$cid" ]]; then
    warn "Cancelado."
    pause
    return
  fi
  local cname
  cname="$(docker inspect -f '{{.Name}}' "$cid" 2>/dev/null | sed 's#^/##' || true)"

  hr
  echo "${BOLD}Acción para:${RST} ${CYA}${cname:-$cid}${RST}"
  echo "1) start"
  echo "2) stop"
  echo "3) restart"
  echo "4) pause"
  echo "5) unpause"
  echo "0) volver"
  local a
  a="$(read_choice "Opción: ")"

  case "$a" in
    1) docker start "$cid" && ok "start OK" ;;
    2) docker stop "$cid" && ok "stop OK" ;;
    3) docker restart "$cid" && ok "restart OK" ;;
    4) docker pause "$cid" && ok "pause OK" ;;
    5) docker unpause "$cid" && ok "unpause OK" ;;
    0) ;;
    *) warn "Opción inválida." ;;
  esac

  pause
}

container_remove() {
  guard_destructive "Eliminar contenedor" || return 0

  local cid
  cid="$(pick_container_flow)"
  if [[ -z "$cid" ]]; then
    warn "Cancelado."
    pause
    return
  fi

  local cname
  cname="$(docker inspect -f '{{.Name}}' "$cid" 2>/dev/null | sed 's#^/##' || true)"

  hr
  echo "Seleccionado: ${BOLD}${cname:-$cid}${RST} (${cid})"
  if confirm "¿Forzar eliminación (incluye stop)?" ; then
    docker rm -f "$cid" && ok "Eliminado (force)."
  else
    docker rm "$cid" && ok "Eliminado."
  fi
  pause
}

remove_stopped_all() {
  guard_destructive "Eliminar TODOS los contenedores detenidos (prune)" || return 0
  hr
  if confirm "¿Seguro? (docker container prune -f)" ; then
    docker container prune -f
    ok "Listo."
  else
    warn "Cancelado."
  fi
  pause
}

images_list() {
  hr
  docker images
  hr
  pause
}

image_remove() {
  guard_destructive "Eliminar imagen (rmi)" || return 0

  hr
  echo "${BOLD}IMÁGENES${RST}"
  docker images --format '{{.Repository}}:{{.Tag}}|{{.ID}}|{{.Size}}' | nl -w2 -s') '
  local n
  n="$(read_choice $'\nNúmero (enter cancela): ')"
  [[ -z "$n" ]] && pause && return

  local iid
  iid="$(docker images --format '{{.ID}}' | sed -n "${n}p" || true)"
  if [[ -z "$iid" ]]; then
    warn "Selección inválida."
    pause
    return
  fi

  if confirm "¿Forzar docker rmi -f?" ; then
    docker rmi -f "$iid" && ok "Imagen eliminada."
  else
    docker rmi "$iid" && ok "Imagen eliminada."
  fi
  pause
}

prune_images() {
  guard_destructive "Limpiar imágenes no usadas (image prune)" || return 0
  hr
  if confirm "¿Seguro? (docker image prune -f)" ; then
    docker image prune -f
    ok "Listo."
  else
    warn "Cancelado."
  fi
  pause
}

volumes_list() {
  hr
  docker volume ls
  hr
  pause
}

prune_volumes() {
  guard_destructive "Limpiar volúmenes no usados (volume prune)" || return 0
  hr
  warn "Esto puede borrar data persistente si no está en uso."
  if confirm "¿Seguro? (docker volume prune -f)" ; then
    docker volume prune -f
    ok "Listo."
  else
    warn "Cancelado."
  fi
  pause
}

networks_list() {
  hr
  docker network ls
  hr
  pause
}

inspect_container() {
  local cid
  cid="$(pick_container_flow)"
  if [[ -z "$cid" ]]; then
    warn "Cancelado."
    pause
    return
  fi

  hr
  echo "${BOLD}docker inspect${RST} ${CYA}${cid}${RST}"
  hr

  if command -v jq >/dev/null 2>&1; then
    docker inspect "$cid" | jq .
  else
    docker inspect "$cid"
  fi

  pause
}

system_prune_full() {
  guard_destructive "System prune FULL (docker system prune -a --volumes)" || return 0
  hr
  warn "OJO: borra contenedores/imágenes/redes/volúmenes NO usados."
  if confirm "¿Seguro de ejecutar (docker system prune -a --volumes -f)?" ; then
    docker system prune -a --volumes -f
    ok "Listo."
  else
    warn "Cancelado."
  fi
  pause
}

mode_toggle() {
  if is_safe_mode; then
    MODE="DEV"
    ok "Modo cambiado a DEV (destructivo habilitado)."
  else
    MODE="SAFE"
    ok "Modo cambiado a SAFE (destructivo bloqueado)."
  fi
  pause
}

edit_this_script() {
  hr
  echo "Editando script con: ${EDITOR_CMD}"
  $EDITOR_CMD "$0"
}

# -------- Menu --------
main_menu() {
  while true; do
    banner
    echo "${BOLD}Contenedores${RST}"
    echo "1) Listar (todos)"
    echo "2) Listar (corriendo)"
    echo "3) Logs follow (Ctrl+C vuelve)"
    echo "4) Exportar logs (opcional .gz)"
    echo "5) Entrar al contenedor (exec shell)"
    echo "6) Start/Stop/Restart/Pause"
    echo "7) Eliminar contenedor  ${YEL}(bloqueado en SAFE)${RST}"
    echo "8) Prune contenedores detenidos ${YEL}(bloqueado en SAFE)${RST}"
    echo
    echo "${BOLD}Recursos${RST}"
    echo "9) Ver imágenes"
    echo "10) Eliminar imagen ${YEL}(bloqueado en SAFE)${RST}"
    echo "11) Image prune ${YEL}(bloqueado en SAFE)${RST}"
    echo "12) Ver volúmenes"
    echo "13) Volume prune ${YEL}(bloqueado en SAFE)${RST}"
    echo "14) Ver redes"
    echo
    echo "${BOLD}Monitoreo / Diagnóstico${RST}"
    echo "15) Stats en vivo (Ctrl+C vuelve)"
    echo "16) Inspect contenedor (json)"
    echo "17) Tip docker compose"
    echo
    echo "${BOLD}Sistema${RST}"
    echo "18) System prune FULL ${RED}(peligroso)${RST} ${YEL}(bloqueado en SAFE)${RST}"
    echo "19) Cambiar modo SAFE/DEV (toggle)"
    echo "99) Editar este script"
    echo "0) Salir"
    hr

    local opt
    opt="$(read_choice "Opción: ")"

    case "$opt" in
      1) list_all ;;
      2) list_running ;;
      3) container_logs_follow ;;
      4) container_logs_export ;;
      5) container_exec_shell ;;
      6) container_start_stop_restart ;;
      7) container_remove ;;
      8) remove_stopped_all ;;
      9) images_list ;;
      10) image_remove ;;
      11) prune_images ;;
      12) volumes_list ;;
      13) prune_volumes ;;
      14) networks_list ;;
      15) stats_live ;;
      16) inspect_container ;;
      17) compose_tip ;;
      18) system_prune_full ;;
      19) mode_toggle ;;
      99) edit_this_script ;;
      0) exit 0 ;;
      *) warn "Opción inválida." ; pause ;;
    esac
  done
}

# -------- Run --------
require_docker
main_menu