import { serve, uuid } from "../_shared/auth.ts";
import { Failure } from "../_shared/errors.ts";
import { rpc, storage, storageUrl } from "../_shared/supabase_admin.ts";

serve(async (uid, b) => {
  const size = b.size_bytes, duration = b.duration_sec;
  if (
    typeof size !== "number" || !Number.isInteger(size) || size < 1 ||
    size > 10485760
  ) throw new Failure(422, "INVALID_SIZE");
  if (
    typeof duration !== "number" || !Number.isInteger(duration) ||
    duration < 2 || duration > 900
  ) throw new Failure(422, "INVALID_DURATION");
  const metadata = {
    teacher_id: uuid(b.teacher_id),
    link_id: uuid(b.link_id),
    assignment_id: b.assignment_id == null ? null : uuid(b.assignment_id),
    parent_submission_id: b.parent_submission_id == null
      ? null
      : uuid(b.parent_submission_id),
    recitation_type: b.recitation_type,
    selection_mode: b.selection_mode,
    selection_meta: b.selection_meta,
    segments: b.segments,
    student_notes: b.student_notes ?? null,
  };
  if (
    metadata.student_notes !== null &&
    typeof metadata.student_notes !== "string"
  ) throw new Failure(422, "INVALID_REQUEST");
  const result = await rpc("internal_prepare_upload", {
    p_student_id: uid,
    p_client_submission_id: uuid(b.client_submission_id),
    p_size_bytes: size,
    p_duration_sec: duration,
    p_metadata: metadata,
  });
  if (result.already_finalized) return result;
  const signed = await storage(
    "object/upload/sign/recitations/" + result.storage_path,
    {},
  );
  const url = storageUrl(signed.url);
  const token = new URL(url).searchParams.get("token");
  if (!token) throw new Failure(503, "UNAVAILABLE");
  const tus = size > 6 * 1024 * 1024;
  return {
    ...result,
    token,
    signed_token: token,
    upload_mode: tus ? "tus" : "direct",
    signed_upload_url: tus ? storageUrl("/upload/resumable/sign") : url,
  };
});
