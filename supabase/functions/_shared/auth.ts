import { base } from "./supabase_admin.ts";
import { errorResponse, Failure, response } from "./errors.ts";
export function uuid(value: unknown): string {
  if (
    typeof value !== "string" ||
    !/^([0-9a-f]{8})-([0-9a-f]{4}-){3}[0-9a-f]{12}$/i.test(value)
  ) throw new Failure(422, "INVALID_REQUEST");
  return value.toLowerCase();
}
export function serve(
  handler: (uid: string, body: Record<string, unknown>) => Promise<unknown>,
) {
  Deno.serve(async (req) => {
    try {
      if (req.method !== "POST") throw new Failure(405, "INVALID_REQUEST");
      const authorization = req.headers.get("Authorization");
      if (!authorization?.match(/^Bearer \S+$/i)) {
        throw new Failure(401, "UNAUTHENTICATED");
      }
      const user = await fetch(base + "/auth/v1/user", {
        headers: {
          Authorization: authorization,
          apikey: Deno.env.get("SUPABASE_ANON_KEY")!,
        },
        signal: AbortSignal.timeout(10000),
      });
      if (user.status >= 500) throw new Failure(503, "UNAVAILABLE");
      if (!user.ok) throw new Failure(401, "UNAUTHENTICATED");
      const { id } = await user.json();
      if (!id) throw new Failure(401, "UNAUTHENTICATED");
      const body = await req.json().catch(() => null);
      if (!body || typeof body !== "object" || Array.isArray(body)) {
        throw new Failure(422, "INVALID_REQUEST");
      }
      return response(await handler(id, body));
    } catch (e) {
      return errorResponse(e);
    }
  });
}
