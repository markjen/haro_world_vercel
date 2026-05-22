# haro_world_vercel

The OSS adoption path for a Next.js Vercel app to reach Meta Glue infra
without fbcode access. Provides TypeScript bindings via `@haro/sdk`, OTel
instrumentation defaults, transport auto-selection between Vercel functions
and fbinfra deploys, and a local-dev mock sidecar.

This sample is **not** "the HARO framework on Vercel". The target user
identity is "Next.js dev who needs to call Meta infra without fbcode access".
See [HARO design §3B.7](https://github.com/metainternal/haro/blob/main/docs/design/2026-05-21-haro-third-party-cloud-deployment.md)
for the value-decomposition rationale.

## Migration path (read the git history)

The repo's three commits trace the actual migration a Next.js team would
make to adopt HARO:

1. **`init: vanilla Next.js Vercel app`** — the starting point. A normal
   Next.js App Router project with `/api/echo` that echoes a request body.
   No HARO involvement.
2. **`add: HARO SDK in client-only mode`** — imports `@haro/sdk`, calls
   `haroClient({...})` from `app/lib/haro.ts`, reads a greeting from
   Configerator inside the route handler. No HTTP-framework change.
3. **`add: Dockerfile + compose for fbinfra/K8s deploy`** — adds the
   Next.js standalone-output Dockerfile and a docker compose stack that
   pairs the Next.js server with the standard mock-sidecar. The same
   source tree now deploys three ways.

`git log --reverse --oneline` shows the adoption story.

## Three deploy paths, one source tree

| Deploy | Command | Sidecar | Transport |
| :--- | :--- | :--- | :--- |
| **Vercel** | `vercel deploy` | Hub-operated sidecar in `--vercel_ingress_port` mode (remote) | HTTPS proto-JSON |
| **fbinfra / K8s / CoreWeave** | `docker build` then the cluster's manifests | Standard Glue sidecar (co-located in the Pod) | gRPC localhost:50051 |
| **Local dev** | `docker compose up --build` | `mock-sidecar` (co-located via compose) | gRPC localhost:50051 |

The route handler in `app/api/echo/route.ts` does not change across the
three deploys. The transport is auto-selected by env at construction time
(see `app/lib/haro.ts`).

## Prerequisites

- Node ≥ 20.19, `pnpm` (or `npm`).
- Docker Compose (for the local dev path).
- `vercel` CLI (for the Vercel path).
- `<repo-parent>/haro/` cloned as a sibling (`@haro/sdk` is consumed from
  the workspace).

## Run via `docker compose` (local dev)

```bash
git clone https://github.com/metainternal/haro.git ../haro
pnpm install
docker compose up --build
scripts/integration-test.sh
```

Browse to `http://localhost:8080/` to see the form; POSTing routes through
the mock sidecar's `--external_port` reverse-proxy to the Next.js standalone
server on port 3000, which calls `haroClient.configerator()` over the gRPC
localhost transport.

## Run via `vercel dev` (Vercel-shape local)

```bash
cp .env.example .env.local
# Edit .env.local: set HARO_SIDECAR_HTTPS_ENDPOINT and HARO_SIDECAR_AUTH_TOKEN
# to point at a sidecar running with --vercel_ingress_port (slice 2c in
# the HARO repo's follow-up plan).
scripts/integration-test-vercel.sh
```

The integration script builds the mock-sidecar from the sibling HARO repo,
starts it in `--vercel_ingress_port` mode with a self-signed cert + a
shared-secret allow-list, runs `vercel dev` with the right env, posts to
`/api/echo`, and asserts that the Configerator-fed greeting flowed through
the HTTPS transport.

## Deploy to Vercel

1. Push this repo to GitHub.
2. Import it as a project in the Vercel dashboard (or `vercel link` + `vercel deploy`).
3. Set the env vars per `.env.example`. `HARO_SIDECAR_HTTPS_ENDPOINT` must
   point at a sidecar instance running with `--vercel_ingress_port` on
   Hub-operated infra (per the architecture in HARO design §5.4).

## Deploy to fbinfra / K8s / CoreWeave

The Dockerfile produces a standalone Next.js server image. Pair it with
the standard Glue sidecar using the same Pod / job-spec patterns the other
`haro_world_*` samples use; see HARO design
[`docs/design/2026-05-21-haro-third-party-cloud-deployment.md`](https://github.com/metainternal/haro/blob/main/docs/design/2026-05-21-haro-third-party-cloud-deployment.md)
§4 (GKE), §5 (CoreWeave), and §3A (web asset packaging).

## Limits

- HARO SDK in client-only mode talks to an **out-of-process** sidecar
  (never an embedded one). This is distinct from the "embedded sidecar"
  mode that the HARO SDK contract explicitly forbids; see SDK contract §1.2.
- The Vercel deploy uses **OTLP/HTTP** not OTLP/gRPC. The local-dev
  compose deploy uses OTLP/gRPC. Slice 8 in the HARO follow-up plan
  generalizes the transport selection across all four SDKs.
- The `/config` mount only exists on the docker-compose / K8s deploys.
  On Vercel, `haro.configerator().getEntity(...)` fetches over HTTPS via
  the sidecar's Configerator module. Slice 9 in the HARO follow-up plan
  lifts this through an explicit `ConfigSource` abstraction so user code
  stays identical across both shapes.

## See also

- [HARO third-party cloud deployment design](https://github.com/metainternal/haro/blob/main/docs/design/2026-05-21-haro-third-party-cloud-deployment.md)
- [HARO sample-repo strategy decision](https://github.com/metainternal/haro/blob/main/docs/decisions/2026-05-20-haro-starter-repository-strategy.md)
- Sibling samples: [haro_world](https://github.com/metainternal/haro_world) (Go),
  [haro_world_ts](https://github.com/metainternal/haro_world_ts) (long-lived
  TypeScript gRPC server using `Harness` instead of `haroClient`),
  [haro_world_py](https://github.com/metainternal/haro_world_py),
  [haro_world_rs](https://github.com/metainternal/haro_world_rs).
