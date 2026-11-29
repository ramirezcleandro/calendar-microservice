#!/usr/bin/env bash
# Script de despliegue. Lo ejecuta GitHub Actions por SSH en cada push a main:
#   bash /opt/calendar-service/deploy/deploy.sh <tag-de-imagen>
# 1. Actualiza el repositorio (compose y scripts)
# 2. Descarga la nueva imagen desde Docker Hub
# 3. Reinicia los contenedores
# 4. Verifica que el servicio responda en /health
set -euo pipefail

APP_DIR=/opt/calendar-service
export IMAGE_TAG="${1:-latest}"

cd "$APP_DIR"
echo "==> Actualizando repositorio"
git fetch --quiet origin main
git reset --hard --quiet origin/main

cd deploy
echo "==> Descargando imagen (tag: $IMAGE_TAG)"
docker compose --env-file .env -f docker-compose.prod.yml pull calendario-webapi

echo "==> Levantando servicios"
docker compose --env-file .env -f docker-compose.prod.yml up -d

echo "==> Limpiando imágenes antiguas"
docker image prune -f > /dev/null

echo "==> Verificando salud del servicio"
for i in $(seq 1 30); do
	if curl -fs http://localhost:7020/health > /dev/null; then
		echo "Servicio desplegado y saludable (tag: $IMAGE_TAG)"
		exit 0
	fi
	sleep 5
done

echo "El servicio no respondió en /health"
docker logs --tail 50 calendario-webapi
exit 1
