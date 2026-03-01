# Portainer + Logs (Server)

Stack gratuito para gestionar contenedores Docker en tu servidor con UI web:

- `Portainer CE`: gestión de contenedores, consola (`exec`), restart/stop, inspección y logs
- `Dozzle`: visor liviano de logs en tiempo real (multi-contenedor)
- Script local `export-logs.sh`: exportación de logs a archivo (`.log` / `.log.gz`)

## Qué cubre

1. Conectarte y gestionar contenedores del servidor (Portainer)
2. Ver logs de contenedores (Portainer y Dozzle)
3. Exportar logs de contenedores (script incluido)
4. Configurar puertos de acceso por variables

## Dependencias (servidor)

- Docker Engine instalado
- Docker Compose plugin (`docker compose`)
- Usuario con permisos para Docker (`docker` group) o usar `sudo`
- Puertos abiertos en firewall (según lo que configures):
  - `9443` (Portainer HTTPS)
  - `9000` (Portainer HTTP, opcional)
  - `8088` (Dozzle)

## Importante de seguridad

- Montar `/var/run/docker.sock` da acceso administrativo al host Docker.
- Si expones estas UIs a Internet, usa al menos:
  - firewall con IPs permitidas
  - reverse proxy con TLS real
  - credenciales fuertes (Portainer)
- Si el servidor ya tiene proxy (Nginx/Traefik/Caddy), puedes exponer solo puertos internos y publicar detrás del proxy.

## Archivos

- `docker-compose.yml`
- `.env.example`
- `scripts/export-logs.sh`

## Configuración rápida

1. Copia esta carpeta al servidor (por ejemplo: `/opt/infra-admin`)
2. Crea `.env` desde `.env.example`
3. Ajusta puertos si necesitas evitar conflictos
4. Levanta el stack

```bash
cd /opt/infra-admin
cp .env.example .env
docker compose --env-file .env up -d
```

## Acceso

- Portainer (HTTPS): `https://TU_IP:9443`
- Portainer (HTTP): `http://TU_IP:9000`
- Dozzle (logs): `http://TU_IP:8088`

En el primer acceso a Portainer:

1. Crea usuario admin
2. Elige entorno local (`Get Started` / local Docker)
3. Ya deberías ver todos los contenedores del host

## Uso para tus 3 necesidades

### 1) Conectarte a contenedores

En Portainer:

- `Containers` -> selecciona contenedor -> `Console`
- Requiere que el contenedor tenga `sh` o `bash`

### 2) Ver logs

Opciones:

- Portainer: `Containers` -> contenedor -> `Logs`
- Dozzle: vista centralizada de logs en tiempo real

### 3) Exportar logs

Usa el script incluido:

```bash
chmod +x scripts/export-logs.sh
./scripts/export-logs.sh <contenedor>
```

Ejemplos:

```bash
./scripts/export-logs.sh automation-n8n
./scripts/export-logs.sh automation-evolution-api ./exports
./scripts/export-logs.sh automation-n8n ./exports 500 gzip
```

Formato:

- argumento 1: nombre o ID de contenedor
- argumento 2 (opcional): directorio destino (default `./exports`)
- argumento 3 (opcional): `tail` líneas (default `all`)
- argumento 4 (opcional): `gzip` para comprimir

## Operación diaria

Levantar / actualizar:

```bash
docker compose --env-file .env up -d
```

Ver estado:

```bash
docker compose --env-file .env ps
```

Bajar stack:

```bash
docker compose --env-file .env down
```

## Personalización útil

- Cambiar puerto de Portainer HTTPS: `PORTAINER_HTTPS_PORT=9444`
- Deshabilitar HTTP (recomendado en producción): elimina el mapeo `9000:9000` en `docker-compose.yml`
- Fijar versiones de imágenes: reemplaza `latest` por tags específicos en `.env`

## Nota sobre exportación avanzada de logs

Portainer/Dozzle son excelentes para visualización. Para exportaciones repetibles con nombre/fecha, el script incluido suele ser más práctico y automatizable.

