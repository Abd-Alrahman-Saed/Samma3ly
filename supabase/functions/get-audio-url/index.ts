import { serve, uuid } from "../_shared/auth.ts";
import { Failure } from "../_shared/errors.ts";
import { admin, storage, storageUrl } from "../_shared/supabase_admin.ts";

serve(async (uid, b) => {
  const kind = b.kind === undefined ? "submission" : b.kind;
  if (kind !== "submission" && kind !== "feedback") {
    throw new Failure(422, "INVALID_REQUEST");
  }

  if (kind === "feedback") {
    const evalId = uuid(b.evaluation_id);
    const query =
      "id,student_id,teacher_id,status,feedback_audio_status,feedback_audio_storage_path,feedback_audio_expires_at,recitation_submissions!inner(teacher_student_links!inner(status,teacher_id,student_id))";
    const res = await admin(
      "/rest/v1/recitation_evaluations?id=eq." + evalId + "&select=" + query,
    );
    if (!res.ok) throw new Failure(503, "UNAVAILABLE");
    const [row] = await res.json();
    const link = row?.recitation_submissions?.teacher_student_links;
    const isAuthorizedStudent = row?.student_id === uid &&
      row?.status === "published";
    const isAuthorizedTeacher = row?.teacher_id === uid &&
      link?.status === "active" &&
      link.teacher_id === uid &&
      link.student_id === row.student_id;

    if (!row || (!isAuthorizedStudent && !isAuthorizedTeacher)) {
      throw new Failure(403, "ACCESS_DENIED");
    }
    if (
      row.feedback_audio_status !== "available" ||
      !row.feedback_audio_storage_path ||
      !row.feedback_audio_expires_at ||
      Date.parse(row.feedback_audio_expires_at) <= Date.now()
    ) {
      throw new Failure(410, "AUDIO_EXPIRED");
    }
    const { signedURL } = await storage(
      "object/sign/recitations/" + row.feedback_audio_storage_path,
      { expiresIn: 600 },
    );
    return { signed_url: storageUrl(signedURL), expires_in: 600 };
  }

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
