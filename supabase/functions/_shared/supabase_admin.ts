import { databaseFailure, Failure } from "./errors.ts";
export const base = Deno.env.get("SUPABASE_URL")!;
const key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
export async function admin(path: string, options: RequestInit = {}) {
  const headers = new Headers(options.headers);
  headers.set("apikey", key);
  headers.set("Authorization", "Bearer " + key);
  headers.set("Content-Type", "application/json");
  return await fetch(base + path, {
    ...options,
    headers,
    redirect: "error",
    signal: AbortSignal.timeout(15000),
  });
}
export async function rpc(name: string, body: Record<string, unknown>) {
  const res = await admin("/rest/v1/rpc/" + name, {
    method: "POST",
    body: JSON.stringify(body),
  });
  const data = await res.json();
  if (!res.ok) {
    databaseFailure(data.message, name === "internal_finalize_submission");
  }
  return data;
}
export async function storage(path: string, body: unknown, method = "POST") {
  const res = await admin("/storage/v1/" + path, {
    method,
    body: JSON.stringify(body),
  });
  if (!res.ok) throw new Failure(503, "UNAVAILABLE");
  return await res.json();
}
// The local gateway runs on a Docker-only hostname inside the Edge worker.
export function storageUrl(path: string) {
  const origin = new URL(base);
  if (
    origin.hostname === "kong" || origin.hostname.startsWith("supabase_kong_")
  ) {
    origin.host = "127.0.0.1:54321";
  }
  return new URL("/storage/v1" + path, origin).href;
}
