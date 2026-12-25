import { errorResponse, response } from "./errors.ts";
import { authorized } from "./internal.ts";
import { rpc } from "./supabase_admin.ts";

const SEMVER_RE = /^[0-9]+\.[0-9]+\.[0-9]+([-.+][0-9A-Za-z.-]+)?$/;

export type BroadcastRpcResult = {
  version: string;
  enqueued_count: number;
};

export type BroadcastDeps = {
  callRpc: (name: string, body: Record<string, unknown>) => Promise<unknown>;
};

const defaultDeps: BroadcastDeps = {
  callRpc: rpc,
};

function parseOptionalText(
  raw: unknown,
  maxLen: number,
): { ok: true; value: string | null } | { ok: false } {
  if (raw === undefined || raw === null) return { ok: true, value: null };
  if (typeof raw !== "string") return { ok: false };
  const trimmed = raw.trim();
  if (trimmed.length === 0) return { ok: true, value: null };
  if (trimmed.length > maxLen) return { ok: false };
  return { ok: true, value: trimmed };
}

export async function runBroadcastAppUpdate(
  req: Request,
  secret: string | undefined,
  deps: BroadcastDeps = defaultDeps,
): Promise<Response> {
  if (!await authorized(req, "X-Cron-Secret", secret)) {
    return response({ code: "UNAUTHENTICATED" }, 401);
  }
  if (req.method !== "POST") {
    return response({ code: "INVALID_REQUEST" }, 405);
  }

  let body: Record<string, unknown>;
  try {
    const parsed = await req.json();
    if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
      return response({ code: "INVALID_REQUEST" }, 422);
    }
    body = parsed as Record<string, unknown>;
  } catch {
    return response({ code: "INVALID_REQUEST" }, 422);
  }

  if (typeof body.version !== "string") {
    return response({ code: "INVALID_REQUEST" }, 422);
  }
  const cleanVersion = body.version.trim().replace(/^[vV]/, "");
  if (!cleanVersion || cleanVersion.length > 32 || !SEMVER_RE.test(cleanVersion)) {
    return response({ code: "INVALID_REQUEST" }, 422);
  }

  const titleParsed = parseOptionalText(body.title_ar, 120);
  const bodyParsed = parseOptionalText(body.body_ar, 300);
  if (!titleParsed.ok || !bodyParsed.ok) {
    return response({ code: "INVALID_REQUEST" }, 422);
  }

  try {
    const result = await deps.callRpc("internal_broadcast_app_update", {
      p_version: cleanVersion,
      p_title_ar: titleParsed.value,
      p_body_ar: bodyParsed.value,
    }) as BroadcastRpcResult;

    return response({
      status: "ok",
      version: result?.version ?? cleanVersion,
      enqueued_count: typeof result?.enqueued_count === "number"
        ? result.enqueued_count
        : 0,
    });
  } catch (e) {
    return errorResponse(e);
  }
}
