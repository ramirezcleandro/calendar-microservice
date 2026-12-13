#!/bin/sh
# Crea la topología de RabbitMQ que necesita el microservicio Calendario de Entregas
# (subconjunto de ms-infrastructure/rabbitmq/definitions.json del curso).
#
# Lo ejecuta el contenedor efímero "rabbitmq-init" en cada despliegue, usando la
# API HTTP de management. Es idempotente: repetirlo no duplica nada.
#
# Variables de entorno (definidas en docker-compose.prod.yml):
#   RABBITMQ_API_URL   URL base de la API de management (red interna de Docker)
#   RABBITMQ_USER      usuario administrador
#   RABBITMQ_PASSWORD  contraseña (desde deploy/.env)
set -eu

VHOST="%2F" # vhost "/" codificado para URL

# Llama a la API de management y aborta si la respuesta no es 2xx.
request() {
	local method="$1"
	local path="$2"
	local body="$3"
	local code

	code=$(curl -s -o /dev/null -w "%{http_code}" \
		-u "${RABBITMQ_USER}:${RABBITMQ_PASSWORD}" \
		-H "content-type: application/json" \
		-X "$method" "${RABBITMQ_API_URL}/${path}" -d "$body")

	case "$code" in
		2??) echo "  OK    $method $path" ;;
		*)
			echo "  ERROR $code: $method $path" >&2
			exit 1
			;;
	esac
}

echo "==> Exchanges"
request PUT "exchanges/${VHOST}/meal-plans" '{"type":"topic","durable":true}'
request PUT "exchanges/${VHOST}/patients" '{"type":"topic","durable":true}'
request PUT "exchanges/${VHOST}/calendar" '{"type":"topic","durable":true}'
request PUT "exchanges/${VHOST}/dead-letter-exchange" '{"type":"fanout","durable":true}'

echo "==> Colas"
request PUT "queues/${VHOST}/ms-calendar-queue" '{"durable":true,"arguments":{"x-dead-letter-exchange":"dead-letter-exchange"}}'
request PUT "queues/${VHOST}/dlq" '{"durable":true}'

# POST: RabbitMQ no duplica un binding idéntico (misma routing key y argumentos)
echo "==> Bindings"
request POST "bindings/${VHOST}/e/meal-plans/q/ms-calendar-queue" '{"routing_key":"meal-plan.*"}'
request POST "bindings/${VHOST}/e/patients/q/ms-calendar-queue" '{"routing_key":"patient.*"}'
request POST "bindings/${VHOST}/e/dead-letter-exchange/q/dlq" '{"routing_key":""}'

echo "Topología de RabbitMQ lista"
