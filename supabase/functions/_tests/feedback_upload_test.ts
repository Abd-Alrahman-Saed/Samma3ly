import { createClient } from "@supabase/supabase-js";

// Teacher voice feedback Edge Function integration tests (AC-2, AC-3, AC-5).
// Disposable local stack only (http://127.0.0.1:54321). Run with `deno test --allow-net --allow-env`.
const base = "http://127.0.0.1:54321";
const options = {
  auth: {
    persistSession: false,
    autoRefreshToken: false,
    detectSessionInUrl: false,
  },
};

function check(condition: unknown, label: string): asserts condition {
  if (!condition) throw new Error(label);
}

// Two seconds of synthetic mono silence, AAC-LC M4A (same synthetic fixture as upload_pipeline_test.ts).
const validM4a = Uint8Array.from(
  atob(
    "AAAAHGZ0eXBNNEEgAAACAE00QSBpc29taXNvMgAAAAhmcmVlAAAA121kYXTcAExhdmM2My4xLjEwMgACMEAOARggBwEYIAcB" +
      "GCAHARggBwEYIAcBGCAHARggBwEYIAcBGCAHARggBwEYIAcBGCAHARggBwEYIAcBGCAHARggBwEYIAcBGCAHARggBwEYIAcB" +
      "GCAHARggBwEYIAcBGCAHARggBwEYIAcBGCAHARggBwEYIAcBGCAHARggBwEYIAcBGCAHARggBwEYIAcBGCAHARggBwEYIAcB" +
      "GCAHARggBwEYIAcBGCAHARggBwEYIAcBGCAHARggBwEYIAcAAAO6bW9vdgAAAGxtdmhkAAAAAAAAAAAAAAAAAABdwAAAv4AA" +
      "AQAAAQAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA" +
      "AAAAAAAAAgAAAuV0cmFrAAAAXHRraGQAAAADAAAAAAAAAAAAAAABAAAAAAAAv4AAAAAAAAAAAAAAAAEBAAAAAAEAAAAAAAAA" +
      "AAAAAAAAAAABAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAAAAAkZWR0cwAAABxlbHN0AAAAAAAAAAEAAL+AAAAAAAABAAAA" +
      "AAJdbWRpYQAAACBtZGhkAAAAAAAAAAAAAAAAAABdwAAAv4BVxAAAAAAALWhkbHIAAAAAAAAAAHNvdW4AAAAAAAAAAAAAAABT" +
      "b3VuZEhhbmRsZXIAAAACCG1pbmYAAAAQc21oZAAAAAAAAAAAAAAAJGRpbmYAAAAcZHJlZgAAAAAAAAABAAAADHVybCAAAAAB" +
      "AAABzHN0YmwAAABqc3RzZAAAAAAAAAABAAAAWm1wNGEAAAAAAAAAAQAAAAAAAAAAAAEAEAAAAABdwAAAAAAANmVzZHMAAAAA" +
      "AwCAgIAiAAIABIAAgIAUQAIVAAAAAAABgIAgAQAAAQAAgIACAQAAAAAYc3R0cwAAAAAAAAABAAAAAwAABAAAAAAAc3RzYwAA" +
      "AAAAAAABAAAAAQAAAAMAAAABAAAAHHN0c3oAAAAAAAAAAAAAAAADAAAAWgAAAD0AAAA9AAAAFHN0Y28AAAAAAAAAAQAAADAA" +
      "AAAGdWR0YQAAAF5tZXRhAAAAAAAAACFoZGxyAAAAAAAAAABtZGlyYXBwbAAAAAAAAAAAAAAAAC1pbHN0AAAAJalnZW4AAAAA" +
      "HWRhdGEAAAABAAAAAEV4YW1wbGU=",
  ),
  (c) => c.charCodeAt(0),
);

async function callFn(
  fn: string,
  token: string,
  anonKey: string,
  body: Record<string, unknown>,
) {
  const res = await fetch(`${base}/functions/v1/${fn}`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      apikey: anonKey,
      Authorization: `Bearer ${token}`,
    },
    body: JSON.stringify(body),
  });
  const json = await res.json().catch(() => ({}));
  return { status: res.status, json };
}

Deno.test("teacher voice feedback upload, M4A validation, and get-audio-url access control", async () => {
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const anonKeyRaw = Deno.env.get("SUPABASE_ANON_KEY");
  check(serviceKey && anonKeyRaw, "Set SUPABASE_SERVICE_ROLE_KEY and SUPABASE_ANON_KEY");
  const anonKey: string = anonKeyRaw;

  const admin = createClient(base, serviceKey, options);
  const runId = crypto.randomUUID().slice(0, 8);

  async function makeUser(role: "teacher" | "student", tag: string) {
    const email = `fb-${tag}-${runId}@example.test`;
    const password = "TestPassword!123";
    const { data: created, error } = await admin.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
    });
    check(!error && created.user, `createUser ${tag}`);
    const uid = created.user.id;
    await admin.from("profiles").update(
      role === "teacher" ? { is_teacher: true } : { is_student: true },
    ).eq("id", uid);
    const client = createClient(base, anonKey, options);
    const { data: signed, error: signErr } = await client.auth.signInWithPassword({
      email,
      password,
    });
    check(!signErr && signed.session, `signIn ${tag}`);
    return { uid, token: signed.session.access_token, client };
  }

  const teacher = await makeUser("teacher", "t1");
  const otherTeacher = await makeUser("teacher", "t2");
  const student = await makeUser("student", "s1");

  try {
    const { data: link, error: linkErr } = await admin
      .from("teacher_student_links")
      .insert({
        teacher_id: teacher.uid,
        student_id: student.uid,
        status: "active",
      })
      .select("id")
      .single();
    check(!linkErr && link, "create active link");

    const { data: sub, error: subErr } = await admin
      .from("recitation_submissions")
      .insert({
        client_submission_id: crypto.randomUUID(),
        link_id: link.id,
        teacher_id: teacher.uid,
        student_id: student.uid,
        recitation_type: "new_memorization",
        selection_mode: "full_surah",
        portion_label_ar: "سورة الإخلاص",
        audio_storage_path: `${student.uid}/sub-${runId}.m4a`,
        audio_size_bytes: validM4a.length,
        audio_duration_sec: 15,
        audio_status: "available",
        audio_expires_at: new Date(Date.now() + 86400_000 * 30).toISOString(),
        status: "submitted",
      })
      .select("id")
      .single();
    check(!subErr && sub, "create submission");

    // AC-5: Student and unrelated teacher denied with 403 ACCESS_DENIED (RF-1)
    const studentDeny = await callFn("initiate-feedback-upload", student.token, anonKey, {
      submission_id: sub.id,
      client_feedback_id: crypto.randomUUID(),
      size_bytes: validM4a.length,
      duration_sec: 10,
    });
    check(
      studentDeny.status === 403 && studentDeny.json.code === "ACCESS_DENIED",
      `student initiate expected 403 ACCESS_DENIED, got ${studentDeny.status} ${studentDeny.json.code}`,
    );

    const otherTeacherDeny = await callFn("initiate-feedback-upload", otherTeacher.token, anonKey, {
      submission_id: sub.id,
      client_feedback_id: crypto.randomUUID(),
      size_bytes: validM4a.length,
      duration_sec: 10,
    });
    check(
      otherTeacherDeny.status === 403 && otherTeacherDeny.json.code === "ACCESS_DENIED",
      `unrelated teacher expected 403 ACCESS_DENIED, got ${otherTeacherDeny.status}`,
    );

    // AC-2: Bounds validation (>5MB, >300s, <2s)
    const oversize = await callFn("initiate-feedback-upload", teacher.token, anonKey, {
      submission_id: sub.id,
      client_feedback_id: crypto.randomUUID(),
      size_bytes: 5 * 1024 * 1024 + 1,
      duration_sec: 10,
    });
    check(oversize.status === 422 && oversize.json.code === "INVALID_SIZE", "oversize 422");

    const overlong = await callFn("initiate-feedback-upload", teacher.token, anonKey, {
      submission_id: sub.id,
      client_feedback_id: crypto.randomUUID(),
      size_bytes: 1024,
      duration_sec: 301,
    });
    check(overlong.status === 422 && overlong.json.code === "INVALID_DURATION", "overlong 422");

    // AC-2: Non-M4A bytes rejected and quarantined on finalize
    const badId = crypto.randomUUID();
    const badBytes = new TextEncoder().encode("NOT_AN_M4A_FILE_CONTENT_1234567890");
    const badInit = await callFn("initiate-feedback-upload", teacher.token, anonKey, {
      submission_id: sub.id,
      client_feedback_id: badId,
      size_bytes: badBytes.length,
      duration_sec: 10,
    });
    check(badInit.status === 200 && badInit.json.signed_upload_url, "bad init 200");
    const badPut = await fetch(badInit.json.signed_upload_url, {
      method: "PUT",
      headers: { "Content-Type": "audio/mp4" },
      body: badBytes,
    });
    await badPut.body?.cancel();
    check(badPut.ok, "bad PUT ok");
    const badFin = await callFn("finalize-feedback-upload", teacher.token, anonKey, {
      client_feedback_id: badId,
    });
    check(
      badFin.status === 422 && badFin.json.code === "INVALID_AUDIO_FORMAT",
      `non-M4A expected 422 INVALID_AUDIO_FORMAT, got ${badFin.status} ${badFin.json.code}`,
    );

    // AC-2: Valid M4A upload -> finalize -> publish -> get-audio-url (kind: feedback)
    const fbId = crypto.randomUUID();
    const init = await callFn("initiate-feedback-upload", teacher.token, anonKey, {
      submission_id: sub.id,
      client_feedback_id: fbId,
      size_bytes: validM4a.length,
      duration_sec: 10,
    });
    check(init.status === 200 && init.json.signed_upload_url, "valid init 200");
    const put = await fetch(init.json.signed_upload_url, {
      method: "PUT",
      headers: { "Content-Type": "audio/mp4" },
      body: validM4a,
    });
    await put.body?.cancel();
    check(put.ok, "valid PUT ok");
    const fin = await callFn("finalize-feedback-upload", teacher.token, anonKey, {
      client_feedback_id: fbId,
    });
    check(fin.status === 200, `finalize expected 200, got ${fin.status}`);

    const { data: pub, error: pubErr } = await teacher.client.rpc("rpc_publish_evaluation", {
      p_submission_id: sub.id,
      p_outcome: "اجتاز",
      p_feedback_intent_id: fbId,
    });
    check(!pubErr && pub?.evaluation_id, "publish evaluation with feedback");

    const studentUrl = await callFn("get-audio-url", student.token, anonKey, {
      kind: "feedback",
      evaluation_id: pub.evaluation_id,
    });
    check(studentUrl.status === 200 && studentUrl.json.signed_url, "student gets signed URL after publish");

    const otherUrl = await callFn("get-audio-url", otherTeacher.token, anonKey, {
      kind: "feedback",
      evaluation_id: pub.evaluation_id,
    });
    check(otherUrl.status === 403 && otherUrl.json.code === "ACCESS_DENIED", "unrelated user denied signed URL");
  } finally {
    await admin.auth.admin.deleteUser(teacher.uid);
    await admin.auth.admin.deleteUser(otherTeacher.uid);
    await admin.auth.admin.deleteUser(student.uid);
  }
});
