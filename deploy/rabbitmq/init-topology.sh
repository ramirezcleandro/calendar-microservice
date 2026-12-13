#!/bin/sh
# Crea la topología de RabbitMQ que necesita el microservicio Calendario de Entregas
# (subconjunto de ms-infrastructure/rabbitmq/definitions.json del curso).
#
# Lo ejecuta el contenedor efímero "rabbitmq-init" en cada despliegue, usando la
# API HTTP de management. Las llamadas PUT son idempotentes: repetirlas no duplica nada.
#
# Variables de entorno: RABBITMQ_HOST, RABBITMQ_USER, RABBITMQ_PASSWORD
set -eu

API="http://${RABBITMQ_HOST}:15672/api"
VHOST="%2F" # vhost "/" codificado para URL

put() {
	# $1 = ruta de la API, $2 = cuerpo JSON
	code=$(curl -s -o /dev/null -w "%{http_code}" -u "${RABBITMQ_USER}:${RABBITMQ_PASSWORD}" \
		-H "content-type: application/json" -X PUT "${API}/$1" -d "$2")
	case "$code" in
		2??) echo "  OK   $1" ;;
		*) echo "  ERROR ($code) $1" && exit 1 ;;
	esac
}

post() {
	code=$(curl -s -o /dev/null -w "%{http_code}" -u "${RABBITMQ_USER}:${RABBITMQ_PASSWORD}" \
		-H "content-type: application/json" -X POST "${API}/$1" -d "$2")
	case "$code" in
		2??) echo "  OK   $1 $2" ;;
		*) echo "  ERROR ($code) $1" && exit 1 ;;
	esac
}

echo "==> Exchanges"
put "exchanges/${VHOST}/meal-plans" '{"type":"topic","durable":true}'           # publica ms-meal-plans; consume este servicio
put "exchanges/${VHOST}/patients" '{"type":"topic","durable":true}'             # publica ms-patients
put "exchanges/${VHOST}/calendar" '{"type":"topic","durable":true}'             # publica este servicio
put "exchanges/${VHOST}/dead-letter-exchange" '{"type":"fanout","durable":true}'

echo "==> Colas"
put "queues/${VHOST}/ms-calendar-queue" '{"durable":true,"arguments":{"x-dead-letter-exchange":"dead-letter-exchange"}}'
put "queues/${VHOST}/dlq" '{"durable":true}'

echo "==> Bindings (POST: RabbitMQ no duplica un binding idéntico)"
post "bindings/${VHOST}/e/meal-plans/q/ms-calendar-queue" '{"routing_key":"meal-plan.*"}'
post "bindings/${VHOST}/e/patients/q/ms-calendar-queue" '{"routing_key":"patient.*"}'
post "bindings/${VHOST}/e/dead-letter-exchange/q/dlq" '{"routing_key":""}'

echo "Topología de RabbitMQ lista"
