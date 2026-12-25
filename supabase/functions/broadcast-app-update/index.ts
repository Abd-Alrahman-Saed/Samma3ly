import { runBroadcastAppUpdate } from "../_shared/broadcast_app_update.ts";

Deno.serve((req) =>
  runBroadcastAppUpdate(req, Deno.env.get("CRON_SHARED_SECRET"))
);
