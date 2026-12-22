#!/bin/bash
set -e

OPENCODE_PASSWORD="${OPENCODE_PASSWORD:-qweqweqwe}"
SERVER_URL="http://127.0.0.1:4096"

if [ $# -gt 0 ]; then
    echo "==> Запускаем opencode с аргументами: $*"
    docker compose run --rm opencode-env opencode "$@"
    exit 0
fi

echo "==> Поднимаем strata; compose дождётся его healthy и стартует opencode server (порт 4096)..."
docker compose up -d

echo "==> Ждем, пока сервер opencode ответит на ${SERVER_URL}..."
for i in $(seq 1 30); do
    if curl -sf -u "opencode:${OPENCODE_PASSWORD}" "${SERVER_URL}/api/info" >/dev/null 2>&1; then
        echo -e "\n==> Сервер готов!"
        break
    fi
    if [ "$i" = 30 ]; then
        echo -e "\nОшибка: сервер не ответил за 60s. Логи: docker logs opencode-dev"
        exit 1
    fi
    echo -n "."
    sleep 2
done

HOST_IP=$(hostname -I 2>/dev/null | awk '{print $1}')
HOST_IP=${HOST_IP:-<host-ip>}

echo ""
echo "Сервер:   http://${HOST_IP}:4096 (пароль OPENCODE_PASSWORD)"
echo "Desktop:  server address http://${HOST_IP}:4096"
echo "Web:      docker exec opencode-dev opencode pair   # ссылка/QR"
echo "Стоп:     docker compose down"
echo ""

docker exec -it \
  -e OPENCODE_PASSWORD="$OPENCODE_PASSWORD" \
  opencode-dev opencode --server "$SERVER_URL"
