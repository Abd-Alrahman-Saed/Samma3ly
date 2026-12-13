import { serve, uuid } from "../_shared/auth.ts";
import { admin, rpc } from "../_shared/supabase_admin.ts";
import { Failure } from "../_shared/errors.ts";
import { deleteAudio } from "../_shared/delete_audio.ts";

serve(async (uid, b) => {
  let target: string | null = null;
  switch (b.action) {
    case "withdraw_submission":
      target = uuid(b.submission_id);
      break;
    case "terminate_link":
      target = uuid(b.link_id);
      break;
    case "delete_cloud_account":
      if (b.confirmation !== "DELETE_CLOUD_ACCOUNT") {
        throw new Failure(422, "INVALID_REQUEST");
      }
      break;
    default:
      throw new Failure(422, "INVALID_REQUEST");
  }
  const paths = await rpc("internal_lifecycle", {
    p_actor: uid,
    p_action: b.action,
    p_target: target,
  });
  await deleteAudio(paths);
  if (b.action === "delete_cloud_account") {
    await rpc("internal_recompute_storage_bytes", {});
    const result = await admin("/auth/v1/admin/users/" + uid, {
      method: "DELETE",
    });
    await result.body?.cancel();
    if (!result.ok) throw new Failure(503, "UNAVAILABLE");
  }
  return { status: "ok" };
});
