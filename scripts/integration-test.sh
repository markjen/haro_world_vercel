#!/usr/bin/env bash
# Integration test for the docker compose / fbinfra deploy path.
# Brings up the Next.js standalone server alongside the mock sidecar,
# posts to /api/echo, asserts the Configerator-fed greeting prefix.

set -euo pipefail

compose=(docker compose)
ext_port="${HARO_EXT_PORT:-8080}"
debug_port="${HARO_DEBUG_PORT:-9090}"
app_port="${HARO_APP_PORT:-3000}"

cleanup() {
  "${compose[@]}" down -v --remove-orphans >/dev/null 2>&1 || true
}
trap cleanup EXIT

"${compose[@]}" up --build -d

wait_http() {
  local url="$1"
  for _ in $(seq 1 60); do
    if curl -fsS "$url" >/dev/null; then
      return 0
    fi
    sleep 1
  done
  printf 'Timed out waiting for %s\n' "$url" >&2
  return 1
}

wait_http "http://localhost:${debug_port}/healthz"
wait_http "http://localhost:${app_port}/"

# The sidecar's --external_port reverse-proxies HTTP traffic to the app's
# port (set to 3000 for Next.js). The /api/echo route reads from
# Configerator and returns a greeting-prefixed response.
response=$(curl -fsS -X POST "http://localhost:${ext_port}/api/echo" \
  -H 'content-type: application/json' \
  -d '{"message":"world"}')
echo "${response}"
echo "${response}" | grep '"message":"haro world"'

# Configerator is materialized through the mock sidecar; assert the file
# made it to the /config mount via the debug endpoint.
curl -fsS "http://localhost:${debug_port}/debug/configs" | grep 'app.json'

printf 'haro_world_vercel docker integration passed\n'
