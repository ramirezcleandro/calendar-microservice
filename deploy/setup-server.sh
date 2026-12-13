#!/usr/bin/env bash
# Configuración inicial del servidor (se ejecuta UNA sola vez como root):
#   curl -fsSL https://raw.githubusercontent.com/ramirezcleandro/calendar-microservice/main/deploy/setup-server.sh | bash
# Instala Docker, clona el repositorio, genera el .env y abre los puertos.
# Es idempotente: se puede volver a ejecutar sin romper nada.
set -euo pipefail

APP_DIR=/opt/calendar-service
REPO_URL=https://github.com/ramirezcleandro/calendar-microservice.git
DOCKERHUB_USER=curbonato

IS_WSL=false
grep -qi microsoft /proc/version && IS_WSL=true

echo "==> Swap de 2 GB (por si la máquina tiene poca RAM)"
if [ "$IS_WSL" = false ] && [ ! -f /swapfile ]; then
	fallocate -l 2G /swapfile
	chmod 600 /swapfile
	mkswap /swapfile > /dev/null
	swapon /swapfile
	echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

echo "==> Instalando Docker y git"
apt-get update -qq
apt-get install -y -qq git curl ufw > /dev/null
if ! command -v docker > /dev/null; then
	curl -fsSL https://get.docker.com | sh
fi

echo "==> Clonando repositorio en $APP_DIR"
if [ ! -d "$APP_DIR/.git" ]; then
	git clone --quiet "$REPO_URL" "$APP_DIR"
fi

echo "==> Generando deploy/.env"
ENV_FILE="$APP_DIR/deploy/.env"
if [ ! -f "$ENV_FILE" ]; then
	cat > "$ENV_FILE" <<EOF
DOCKERHUB_USER=$DOCKERHUB_USER
POSTGRES_PASSWORD=$(openssl rand -hex 16)
RABBITMQ_PASSWORD=$(openssl rand -hex 16)
JWT_KEY=DiplomadoMicroservicios2025SecretoJTWApiSecurity
EOF
	chmod 600 "$ENV_FILE"
fi

if [ "$IS_WSL" = false ]; then
	echo "==> Firewall: SSH, API (7020) y Grafana (3000)"
	ufw allow OpenSSH > /dev/null
	ufw allow 7020/tcp > /dev/null
	ufw allow 3000/tcp > /dev/null
	ufw --force enable > /dev/null
fi

echo "==> Primer despliegue"
bash "$APP_DIR/deploy/deploy.sh" latest

echo
echo "Servidor listo:"
echo "  API:     <IP-del-servidor>:7020/swagger"
echo "  Grafana: <IP-del-servidor>:3000  (usuario: admin)"
echo "  Contraseña de Grafana: grep GRAFANA_ADMIN_PASSWORD $ENV_FILE"
