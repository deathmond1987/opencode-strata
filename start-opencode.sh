#!/bin/bash
set -e

OPENCODE_PASSWORD="${OPENCODE_PASSWORD:-qweqweqwe}"
SERVER_URL="http://127.0.0.1:4096"

if [ $# -gt 0 ]; then
    echo "==> Starting opencode with arguments: $*"
    docker compose run --rm opencode-env opencode "$@"
    exit 0
fi

echo "==> Starting strata; compose will wait for it to become healthy and then start opencode server (port 4096)..."
docker compose up -d

echo "==> Waiting for the opencode server to respond at ${SERVER_URL}..."
for i in $(seq 1 30); do
    if curl -sf -u "opencode:${OPENCODE_PASSWORD}" "${SERVER_URL}/api/info" >/dev/null 2>&1; then
        echo -e "\n==> Server is ready!"
        break
    fi
    if [ "$i" = 30 ]; then
        echo -e "\nError: server did not respond within 60s. Logs: docker logs opencode-dev"
        exit 1
    fi
    echo -n "."
    sleep 2
done

HOST_IP=$(hostname -I 2>/dev/null | awk '{print $1}')
HOST_IP=${HOST_IP:-<host-ip>}

echo ""
echo "Server:   http://${HOST_IP}:4096 (password: OPENCODE_PASSWORD)"
echo "Desktop:  server address http://${HOST_IP}:4096"
echo "Web:      docker exec opencode-dev opencode pair   # link/QR"
echo "Stop:     docker compose down"
echo ""

docker exec -it \
  -e OPENCODE_PASSWORD="$OPENCODE_PASSWORD" \
  opencode-dev opencode --server "$SERVER_URL"
