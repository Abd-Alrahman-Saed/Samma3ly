import { errorResponse, response } from "./errors.ts";
import { authorized } from "./internal.ts";
import { rpc, storage } from "./supabase_admin.ts";

export type RetentionPlan = {
  paths: string[];
  evaluated_expired: number;
  unevaluated_expired: number;
  reminders_sent: number;
  orphans_queued: number;
};

export type RetentionFinish = {
  total_storage_bytes: number;
  warning_threshold_reached: boolean;
  storage_warning_sent: boolean;
};

export type RetentionDeps = {
  callRpc: (name: string, body: Record<string, unknown>) => Promise<unknown>;
  deletePath: (path: string) => Promise<void>;
};

const defaultDeps: RetentionDeps = {
  callRpc: rpc,
  deletePath: async (path: string) => {
    await storage("object/recitations", { prefixes: [path] }, "DELETE");
  },
};

export async function runRetentionSweep(
  req: Request,
  secret: string | undefined,
  deps: RetentionDeps = defaultDeps,
): Promise<Response> {
  if (!await authorized(req, "X-Cron-Secret", secret)) {
    return response({ code: "UNAUTHENTICATED" }, 401);
  }
  if (req.method !== "POST") {
    return response({ code: "INVALID_REQUEST" }, 405);
  }

  let batchLimit = 50;
  try {
    const text = await req.text();
    if (text.trim()) {
      const body = JSON.parse(text);
      if (
        typeof body?.batch_limit === "number" &&
        Number.isFinite(body.batch_limit)
      ) {
        batchLimit = Math.min(Math.max(Math.trunc(body.batch_limit), 1), 100);
      }
    }
  } catch {
    return response({ code: "INVALID_REQUEST" }, 422);
  }

  try {
    const plan = await deps.callRpc("internal_retention_plan", {
      p_batch_limit: batchLimit,
    }) as RetentionPlan;

    let deletedObjects = 0;
    let deleteErrors = 0;
    const attempted: string[] = [];

    for (const path of plan.paths ?? []) {
      try {
        await deps.deletePath(path);
        attempted.push(path);
      } catch {
        deleteErrors++;
      }
    }

    if (attempted.length > 0) {
      deletedObjects = await deps.callRpc("internal_confirm_deletion", {
        p_paths: attempted,
      }) as number;
      if (deletedObjects < attempted.length) {
        deleteErrors += attempted.length - deletedObjects;
      }
    }

    const summary = {
      evaluated_expired: plan.evaluated_expired,
      unevaluated_expired: plan.unevaluated_expired,
      reminders_sent: plan.reminders_sent,
      orphans_queued: plan.orphans_queued,
      deleted_objects: deletedObjects,
      delete_errors: deleteErrors,
    };

    const finish = await deps.callRpc("internal_retention_finish", {
      p_summary: summary,
    }) as RetentionFinish;

    return response({
      status: deleteErrors > 0 ? "partial" : "ok",
      ...summary,
      ...finish,
    });
  } catch (e) {
    return errorResponse(e);
  }
}
