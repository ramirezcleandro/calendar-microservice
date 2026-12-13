#!/usr/bin/env bash
# Script de despliegue. Lo ejecuta GitHub Actions por SSH en cada push a main:
#   bash /opt/calendar-service/deploy/deploy.sh <tag-de-imagen>
# 1. Actualiza el repositorio (compose, scripts y configuración de monitoreo)
# 2. Asegura los secretos que falten en deploy/.env
# 3. Descarga las imágenes y reinicia los contenedores
# 4. Verifica que la API responda en /health y que Grafana esté arriba
set -euo pipefail

APP_DIR=/opt/calendar-service
ENV_FILE="$APP_DIR/deploy/.env"
export IMAGE_TAG="${1:-latest}"
COMPOSE=(docker compose --env-file .env -f docker-compose.prod.yml)

cd "$APP_DIR"
# Hash de la carpeta de monitoreo antes y después de actualizar: si cambió,
# hay que reiniciar esos contenedores para que lean la configuración nueva.
MONITORING_BEFORE=$(git rev-parse HEAD:deploy/monitoring 2>/dev/null || echo none)

echo "==> Actualizando repositorio"
git fetch --quiet origin main
git reset --hard --quiet origin/main

MONITORING_AFTER=$(git rev-parse HEAD:deploy/monitoring 2>/dev/null || echo none)

echo "==> Verificando secretos en deploy/.env"
if ! grep -q '^GRAFANA_ADMIN_PASSWORD=' "$ENV_FILE"; then
	echo "GRAFANA_ADMIN_PASSWORD=$(openssl rand -hex 16)" >> "$ENV_FILE"
	echo "    Contraseña de Grafana generada (ver deploy/.env en el servidor)"
fi

cd deploy
echo "==> Descargando imágenes (API tag: $IMAGE_TAG)"
"${COMPOSE[@]}" pull --quiet

echo "==> Levantando servicios"
"${COMPOSE[@]}" up -d --remove-orphans

if [[ "$MONITORING_BEFORE" != "$MONITORING_AFTER" ]]; then
	echo "==> Configuración de monitoreo modificada: reiniciando el stack de monitoreo"
	"${COMPOSE[@]}" restart prometheus loki alloy grafana
fi

echo "==> Limpiando imágenes antiguas"
docker image prune -f > /dev/null

echo "==> Verificando salud del servicio"
API_OK=false
for i in $(seq 1 30); do
	if curl -fs http://localhost:7020/health > /dev/null; then
		API_OK=true
		break
	fi
	sleep 5
done

if [[ "$API_OK" == false ]]; then
	echo "El servicio no respondió en /health"
	docker logs --tail 50 calendario-webapi
	exit 1
fi
echo "Servicio desplegado y saludable (tag: $IMAGE_TAG)"

# El monitoreo no bloquea el release: si Grafana falla se avisa, pero la API ya está arriba.
echo "==> Verificando monitoreo (Grafana)"
for i in $(seq 1 12); do
	if curl -fs http://localhost:3000/api/health > /dev/null; then
		echo "Grafana disponible en el puerto 3000"
		exit 0
	fi
	sleep 5
done
echo "ADVERTENCIA: Grafana no respondió; revisar con: docker logs grafana"
