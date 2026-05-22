#!/usr/bin/env bash
# Integration test for the Vercel deploy path.
#
# Starts a local mock-sidecar in --vercel_ingress_port mode, points
# `vercel dev` at it via HARO_SIDECAR_HTTPS_ENDPOINT, posts to /api/echo,
# asserts the Configerator-fed greeting prefix flowed through the HTTPS
# transport. Requires the Vercel CLI (`vercel`) on PATH.

set -euo pipefail

HARO_REPO="${HARO_REPO:-../haro}"
PORT_HTTPS="${HARO_VERCEL_INGRESS_PORT:-18443}"
PORT_GRPC="${HARO_GRPC_PORT_LOCAL:-15051}"
PORT_NEXT="${PORT:-3000}"
SECRET="${HARO_SIDECAR_AUTH_TOKEN:-dev-shared-secret}"
WORKDIR=$(mktemp -d)

cleanup() {
  pkill -P $$ 2>/dev/null || true
  rm -rf "${WORKDIR}"
}
trap cleanup EXIT

# Generate self-signed TLS cert for the mock sidecar's vercel-ingress port.
openssl req -x509 -newkey rsa:2048 -nodes -keyout "${WORKDIR}/key.pem" -out "${WORKDIR}/cert.pem" \
  -subj '/CN=localhost' -days 1 >/dev/null 2>&1

# Seed the shared secret file.
printf '%s' "${SECRET}" > "${WORKDIR}/secret"

# Allow-list the route handler's calls.
cat > "${WORKDIR}/scope.json" <<'JSON'
{
  "default": [
    "haro.v1.ConfigeratorSidecar/GetEntityStateless",
    "haro.v1.ServiceRouter/Unary"
  ]
}
JSON

# Build and start the mock sidecar in vercel-ingress mode.
( cd "${HARO_REPO}" && go build -o "${WORKDIR}/mock-sidecar" ./cmd/mock-sidecar )

"${WORKDIR}/mock-sidecar" \
  --grpc_port="${PORT_GRPC}" \
  --config_dir="$(pwd)/configs" \
  --otlp_port=-1 \
  --debug_port=-1 \
  --vercel_ingress_port="${PORT_HTTPS}" \
  --vercel_ingress_cert="${WORKDIR}/cert.pem" \
  --vercel_ingress_key="${WORKDIR}/key.pem" \
  --vercel_ingress_auth_mode=shared-secret \
  --vercel_ingress_shared_secret_file="${WORKDIR}/secret" \
  --vercel_ingress_scope_file="${WORKDIR}/scope.json" \
  --ignore-shutdown-signals=false &
SIDECAR_PID=$!

# Wait for the sidecar to bind.
sleep 2

# Run vercel dev in the background with the right env. NODE_TLS_REJECT_UNAUTHORIZED=0
# is acceptable for the local self-signed cert; production deploys use real CAs.
VERCEL=1 \
HARO_SIDECAR_HTTPS_ENDPOINT="https://localhost:${PORT_HTTPS}" \
HARO_SIDECAR_AUTH_TOKEN="${SECRET}" \
NODE_TLS_REJECT_UNAUTHORIZED=0 \
  vercel dev --listen "${PORT_NEXT}" >/tmp/vercel-dev.log 2>&1 &
VERCEL_PID=$!

# Wait for `vercel dev` to be ready.
for _ in $(seq 1 60); do
  if curl -fsS "http://localhost:${PORT_NEXT}/" >/dev/null; then break; fi
  sleep 1
done

# Post to the route handler; should see the greeting prefix flow through
# the HTTPS transport.
response=$(curl -fsS -X POST "http://localhost:${PORT_NEXT}/api/echo" \
  -H 'content-type: application/json' \
  -d '{"message":"vercel"}')
echo "${response}"
echo "${response}" | grep '"message":"haro vercel"'

kill -TERM "${SIDECAR_PID}" "${VERCEL_PID}" 2>/dev/null || true

printf 'haro_world_vercel vercel integration passed\n'
