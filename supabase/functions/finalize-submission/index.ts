import { serve, uuid } from "../_shared/auth.ts";
import { Failure } from "../_shared/errors.ts";
import { admin, rpc, storage } from "../_shared/supabase_admin.ts";
import { isM4a } from "../_shared/m4a_validator.ts";

serve(async (uid, b) => {
  const ids = {
    p_student_id: uid,
    p_client_submission_id: uuid(b.client_submission_id),
  };
  const obj = await rpc("internal_upload_object", ids);
  if (obj.already_finalized) return obj;
  // A prior request may have committed quarantine but lost the DELETE response.
  if (obj.cleanup_required) {
    await storage(
      "object/recitations",
      { prefixes: [obj.storage_path] },
      "DELETE",
    );
    throw new Failure(422, "INVALID_AUDIO_FORMAT");
  }
  const res = await admin(
    "/storage/v1/object/authenticated/recitations/" + obj.storage_path,
    { headers: { Range: "bytes=0-31" } },
  );
  if (!res.ok) {
    throw new Failure(
      res.status === 404 ? 404 : 503,
      res.status === 404 ? "OBJECT_NOT_FOUND" : "UNAVAILABLE",
    );
  }
  const bytes = new Uint8Array(await res.arrayBuffer());
  if (!isM4a(bytes, obj.size) || obj.size !== obj.expected) {
    const rejected = await rpc("internal_upload_object", {
      ...ids,
      p_reject_version: obj.version,
    });
    if (rejected.already_finalized) return rejected;
    await storage(
      "object/recitations",
      { prefixes: [obj.storage_path] },
      "DELETE",
    );
    throw new Failure(
      422,
      obj.size !== obj.expected ? "INVALID_SIZE" : "INVALID_AUDIO_FORMAT",
    );
  }
  return await rpc("internal_finalize_submission", {
    ...ids,
    p_actual_size_bytes: obj.size,
    p_object_version: obj.version,
  });
});
