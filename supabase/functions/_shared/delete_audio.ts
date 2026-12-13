import { rpc, storage } from "./supabase_admin.ts";
import { Failure } from "./errors.ts";

export async function deleteAudio(paths: string[]) {
  for (let start = 0; start < paths.length; start += 50) {
    const batch = paths.slice(start, start + 50);
    await storage("object/recitations", { prefixes: batch }, "DELETE");
    const removed = await rpc("internal_confirm_deletion", { p_paths: batch });
    if (removed !== batch.length) throw new Failure(503, "UNAVAILABLE");
  }
}
