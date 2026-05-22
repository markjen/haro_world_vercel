/**
 * Vanilla Next.js route handler. Echoes the request message back.
 *
 * Commit 2 of this repo wires the HARO SDK into this handler so the same
 * route also reads from Configerator and (optionally) calls downstream
 * Meta services via the sidecar's ServiceRouter module.
 */

import { NextResponse } from "next/server";

export async function POST(request: Request) {
  const body = (await request.json().catch(() => null)) as { message?: string } | null;
  const message = body?.message ?? "";
  return NextResponse.json({ message });
}
