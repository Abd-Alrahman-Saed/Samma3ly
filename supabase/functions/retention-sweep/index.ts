import { runRetentionSweep } from "../_shared/retention_runner.ts";

Deno.serve((req) => runRetentionSweep(req, Deno.env.get("CRON_SHARED_SECRET")));
