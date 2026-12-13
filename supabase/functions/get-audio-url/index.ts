import { serve, uuid } from "../_shared/auth.ts";
import { Failure } from "../_shared/errors.ts";
import { admin, storage, storageUrl } from "../_shared/supabase_admin.ts";

serve(async (uid, b) => {
  const id = uuid(b.submission_id);
  const query =
    "student_id,teacher_id,audio_status,audio_storage_path,audio_expires_at,teacher_student_links!inner(status,teacher_id,student_id)";
  const res = await admin(
    "/rest/v1/recitation_submissions?id=eq." + id + "&select=" + query,
  );
  if (!res.ok) throw new Failure(503, "UNAVAILABLE");
  const [row] = await res.json();
  const link = row?.teacher_student_links;
  if (
    !row ||
    (row.student_id !== uid &&
      !(row.teacher_id === uid && link?.status === "active" &&
        link.teacher_id === uid && link.student_id === row.student_id))
  ) throw new Failure(403, "ACCESS_DENIED");
  if (
    row.audio_status !== "available" ||
    Date.parse(row.audio_expires_at) <= Date.now()
  ) throw new Failure(410, "AUDIO_EXPIRED");
  const { signedURL } = await storage(
    "object/sign/recitations/" + row.audio_storage_path,
    { expiresIn: 600 },
  );
  return { signed_url: storageUrl(signedURL), expires_in: 600 };
});
