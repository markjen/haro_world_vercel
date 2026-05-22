"use client";

import { useState, type FormEvent } from "react";

export default function Page() {
  const [name, setName] = useState("");
  const [result, setResult] = useState<{ message: string; error?: boolean }>({ message: "" });
  const [submitting, setSubmitting] = useState(false);

  async function onSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (!name.trim()) return;
    setSubmitting(true);
    setResult({ message: "" });
    try {
      const resp = await fetch("/api/echo", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ message: `haro ${name.trim()}` }),
      });
      const body = (await resp.json()) as { message?: string; error?: string };
      if (!resp.ok) {
        throw new Error(body.error ?? `request failed with ${resp.status}`);
      }
      setResult({ message: body.message ?? "" });
    } catch (error) {
      setResult({
        message: error instanceof Error ? error.message : "request failed",
        error: true,
      });
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <main className="shell">
      <section className="panel" aria-labelledby="title">
        <p className="eyebrow">HARO World — Vercel</p>
        <h1 id="title">Hello from a Next.js Vercel app</h1>
        <form id="greeting-form" className="form" onSubmit={onSubmit}>
          <label htmlFor="name">Name</label>
          <div className="control">
            <input
              id="name"
              name="name"
              type="text"
              autoComplete="name"
              maxLength={80}
              placeholder="Ada"
              value={name}
              onChange={(e) => setName(e.target.value)}
              required
            />
            <button type="submit" disabled={submitting}>
              Send
            </button>
          </div>
        </form>
        <output
          id="result"
          className="result"
          aria-live="polite"
          data-state={result.error ? "error" : ""}
        >
          {result.message}
        </output>
      </section>
    </main>
  );
}
