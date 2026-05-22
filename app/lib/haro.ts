/**
 * Single source of HARO client initialization for the Next.js app.
 *
 * The factory does NOT bind a TCP listener, install signal handlers, or
 * print HARO_READY — Next.js already owns those. Transport is auto-selected
 * from env at construction time:
 *
 *   - VERCEL=1 with HARO_SIDECAR_HTTPS_ENDPOINT → HTTPS to the sidecar's
 *     --vercel_ingress_port (TLS + Authorization: Bearer <token>).
 *   - Otherwise → gRPC to HARO_SIDECAR_GRPC_ADDR (default localhost:50051).
 *
 * The same route handler in app/api/echo/route.ts uses this client
 * unchanged across both transports.
 */

import { haroClient } from "@haro/sdk";

export const haro = haroClient({
  service: "haro-world-vercel",
  serviceVersion: process.env.GIT_SHA ?? process.env.VERCEL_GIT_COMMIT_SHA ?? "0.0.0",
});
