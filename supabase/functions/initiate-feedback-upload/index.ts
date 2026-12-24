import { serve, uuid } from "../_shared/auth.ts";
import { Failure } from "../_shared/errors.ts";
import { rpc, storage, storageUrl } from "../_shared/supabase_admin.ts";

const MAX_FEEDBACK_SIZE_BYTES = 5 * 1024 * 1024; // 5 MB
const MIN_FEEDBACK_DURATION_SEC = 2;
const MAX_FEEDBACK_DURATION_SEC = 300; // 5 minutes

serve(async (uid, b) => {
  const size = b.size_bytes;
  const duration = b.duration_sec;
  if (
    typeof size !== "number" || !Number.isInteger(size) || size < 1 ||
    size > MAX_FEEDBACK_SIZE_BYTES
  ) throw new Failure(422, "INVALID_SIZE");
  if (
    typeof duration !== "number" || !Number.isInteger(duration) ||
    duration < MIN_FEEDBACK_DURATION_SEC || duration > MAX_FEEDBACK_DURATION_SEC
  ) throw new Failure(422, "INVALID_DURATION");

  const result = await rpc("internal_prepare_feedback_upload", {
    p_teacher_id: uid,
    p_submission_id: uuid(b.submission_id),
    p_client_feedback_id: uuid(b.client_feedback_id),
    p_size_bytes: size,
    p_duration_sec: duration,
  });

  if (result.already_verified) return result;

  const signed = await storage(
    "object/upload/sign/recitations/" + result.storage_path,
    {},
  );
  const url = storageUrl(signed.url);
  const token = new URL(url).searchParams.get("token");
  if (!token) throw new Failure(503, "UNAVAILABLE");

  return {
    ...result,
    token,
    signed_token: token,
    upload_mode: "direct",
    signed_upload_url: url,
  };
});
