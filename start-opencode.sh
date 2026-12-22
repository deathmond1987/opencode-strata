#!/bin/bash
set -e

CONTAINER_NAME="strata"
SHOULD_STOP_STRATA=false

cleanup() {
    if [ "$SHOULD_STOP_STRATA" = true ]; then
        echo -e "\n==> Скрипт завершен. Останавливаю Strata..."
        docker compose -f docker-compose-strata.yml stop
        # Или можно использовать: docker stop "$CONTAINER_NAME"
    fi
}

trap cleanup EXIT INT TERM

echo "==> Проверяем состояние контейнера $CONTAINER_NAME..."
STATUS=$(docker inspect --format='{{.State.Status}}' "$CONTAINER_NAME" 2>/dev/null || echo "not_found")

if [ "$STATUS" = "running" ]; then
    echo "==> Strata уже запущен (был включен ранее), выключать при выходе не будем."
else
    if [ "$STATUS" = "exited" ] || [ "$STATUS" = "created" ]; then
        echo "==> Strata остановлен. Запускаем..."
        docker start "$CONTAINER_NAME"
    else
        echo "==> Strata не найден. Создаем и запускаем через docker-compose-strata.yml..."
        docker compose -f docker-compose-strata.yml up -d
    fi
    SHOULD_STOP_STRATA=true
fi

echo "==> Ждем, пока Strata перейдет в состояние healthy..."
while true; do
  HEALTH_STATUS=$(docker inspect --format='{{if .State.Health}}{{.State.Health.Status}}{{else}}no-healthcheck{{end}}' "$CONTAINER_NAME" 2>/dev/null || echo "starting")
  
  if [ "$HEALTH_STATUS" = "healthy" ] || [ "$HEALTH_STATUS" = "no-healthcheck" ]; then
    echo -e "\n==> Strata готов к работе!"
    break
  elif [ "$HEALTH_STATUS" = "unhealthy" ]; then
    echo -e "\nОшибка: Strata перешел в состояние unhealthy!"
    exit 1
  fi
  
  echo -n "."
  sleep 2
done

if [ $# -gt 0 ]; then
    # Явные аргументы — интерактивный/run-режим opencode (например: ./start-opencode.sh run 'промпт')
    echo "==> Запускаем opencode с аргументами: $*"
    docker compose run --rm opencode-env opencode "$@"
    exit 0
fi

echo "==> Запускаем opencode server (фон, порт 4096)..."
docker compose up -d opencode-env

HOST_IP=$(hostname -I 2>/dev/null | awk '{print $1}')
HOST_IP=${HOST_IP:-<host-ip>}

echo ""
echo "==> Сервер запущен: http://${HOST_IP}:4096"
echo "    Пароль: \$OPENCODE_PASSWORD из docker-compose.yml"
echo ""
echo "Подключение с хоста:"
echo "  TUI:      OPENCODE_PASSWORD=<пароль> opencode --server http://${HOST_IP}:4096"
echo "  Desktop:  в поле server address указать http://${HOST_IP}:4096 и ввести пароль"
echo "  Web:      docker exec opencode-dev opencode pair   # ссылка/QR для входа"
echo ""
echo "Логи:  docker logs -f opencode-dev"
echo "Стоп:  docker compose stop opencode-env"
