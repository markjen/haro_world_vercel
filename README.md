# haro_world_vercel

A vanilla Next.js (App Router) project. This commit is the starting point —
no HARO involvement yet. The next two commits in this repo's history layer
HARO into the existing route handler, then add a Dockerfile and a docker
compose stack so the same source tree also deploys into fbinfra / K8s /
CoreWeave next to the standard HARO sidecar.

## Run locally (today, before HARO is wired in)

```bash
pnpm install
pnpm dev
# http://localhost:3000
```

The form posts to `/api/echo` and echoes the request body back. No external
calls.

## HARO is layered in via `@haro/sdk`

This commit adds `@haro/sdk` as a dependency and wires HARO into the
existing `/api/echo` route handler. The handler now reads a greeting from
Configerator and uses it to prefix the echo response. Crucially the
handler doesn't know which transport is used — gRPC localhost (when running
in compose / K8s / fbinfra) or HTTPS to a remote sidecar's
`--vercel_ingress_port` (when running on Vercel). Transport is
auto-selected from env at construction time in `app/lib/haro.ts`.

### Env

Copy `.env.example` to `.env.local` and uncomment the appropriate pair for
your environment. The defaults assume a co-located sidecar at
`localhost:50051`.

### What this sample becomes

The next commit adds a Dockerfile + docker compose stack so the same
source tree also deploys with the standard HARO sidecar in fbinfra / K8s /
CoreWeave. The
[third-party deployment design doc](https://github.com/metainternal/haro/blob/main/docs/design/2026-05-21-haro-third-party-cloud-deployment.md)
§3.3 and §3B.7 are the canonical framing.

Specifically not "the HARO framework on Vercel". The target user identity
is "Next.js dev who needs to call Meta infra without fbcode access".
