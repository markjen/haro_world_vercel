/**
 * Next.js route handler that uses HARO in client-only mode.
 *
 * Reads a greeting from Configerator via the HARO SDK; the same call works
 * over either transport (gRPC localhost when running in a co-located
 * compose / K8s deploy; HTTPS to the sidecar's --vercel_ingress_port when
 * running on Vercel). The route handler does not know which transport is
 * active.
 *
 * This is the second commit in the haro_world_vercel migration history.
 * The third commit adds a Dockerfile + docker compose stack so this same
 * route handler also runs as a long-lived Node process inside fbinfra /
 * K8s / CoreWeave alongside the standard HARO sidecar.
 */

import { NextResponse } from "next/server";
import { haro } from "@/app/lib/haro";

export async function POST(request: Request) {
  const body = (await request.json().catch(() => null)) as { message?: string } | null;
  const incoming = body?.message ?? "";

  let greeting = "haro";
  try {
    const entity = await haro.configerator().getEntity("app.json");
    const cfg = JSON.parse(entity.bytes.toString("utf8") || "{}") as { greeting?: string };
    if (cfg.greeting) greeting = cfg.greeting;
  } catch (error) {
    // Config fetch failures degrade to the default greeting; surface in logs
    // for observability. In production, the OTel SDK records the error
    // automatically because the HARO client emits a span around the call.
    console.warn("haro_world_vercel: configerator.getEntity failed", error);
  }

  return NextResponse.json({ message: `${greeting} ${incoming}`.trim() });
}
