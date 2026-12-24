import { createClient } from "@supabase/supabase-js";
export function check(value: unknown, label: string): asserts value {
  if (!value) throw new Error(label);
}
export function data<T>(
  r: { data: T | null; error: unknown },
  label: string,
): NonNullable<T> {
  check(!r.error && r.data != null, label);
  return r.data;
}
export const base = "http://127.0.0.1:54321";
export const id = () => crypto.randomUUID();
export const days = (n: number) =>
  new Date(Date.now() - n * 86400000).toISOString();

export function fixture() {
  const key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY"),
    anon = Deno.env.get("SUPABASE_ANON_KEY");
  check(
    Deno.env.get("SUPABASE_URL") === base && key && anon,
    "Local CLI required",
  );
  const options = {
    auth: {
      autoRefreshToken: false,
      persistSession: false,
      detectSessionInUrl: false,
    },
  };
  const db = createClient(base, key, options),
    bucket = db.storage.from("recitations");
  const users: string[] = [], paths: string[] = [];
  async function account(teacher = false) {
    const email = id() + "@example.com", password = id();
    const { data: { user }, error } = await db.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
    });
    check(user && !error, "Account");
    users.push(user.id);
    data(
      await db.from("profiles").update({
        is_teacher: teacher,
        is_student: !teacher,
      }).eq("id", user.id).select().single(),
      "Role",
    );
    const client = createClient(base, anon!, options);
    const { data: { session } } = await client.auth.signInWithPassword({
      email,
      password,
    });
    check(session, "Login");
    async function action(body: unknown, status = 200) {
      const res = await fetch(base + "/functions/v1/lifecycle-action", {
        method: "POST",
        headers: {
          apikey: anon!,
          Authorization: "Bearer " + session!.access_token,
          "Content-Type": "application/json",
        },
        body: JSON.stringify(body),
      });
      const result = await res.json();
      check(
        res.status === status,
        "Lifecycle expected " + status + " got " + res.status + " " +
          (result.code ?? ""),
      );
      return result;
    }
    return { uid: user.id, action, client };
  }
  async function link(teacher_id: string, student_id: string) {
    const link_id = id();
    data(
      await db.from("teacher_student_links").insert({
        id: link_id,
        teacher_id,
        student_id,
        status: "active",
      }).select().single(),
      "Link",
    );
    return { link_id, student_id, teacher_id };
  }
  type Link = Awaited<ReturnType<typeof link>>;
  async function blob(student: string) {
    const path = student + "/" + id() + ".m4a";
    paths.push(path);
    data(
      await bucket.upload(path, new Uint8Array(64), {
        contentType: "audio/mp4",
      }),
      "Storage upload",
    );
    return path;
  }
  const portion = {
    recitation_type: "revision",
    selection_mode: "full_surah",
    portion_label_ar: "الفاتحة",
  };
  async function submission(
    l: Link,
    status = "submitted",
    extra: Record<string, unknown> = {},
  ) {
    const path = await blob(l.student_id), sid = id();
    data(
      await db.from("recitation_submissions").insert({
        ...l,
        ...portion,
        id: sid,
        status,
        client_submission_id: id(),
        audio_storage_path: path,
        audio_size_bytes: 64,
        audio_duration_sec: 5,
        audio_expires_at: days(-60),
        ...extra,
      }).select().single(),
      "Submission",
    );
    if (status === "evaluated") {
      data(
        await db.from("recitation_evaluations").insert({
          submission_id: sid,
          student_id: l.student_id,
          teacher_id: l.teacher_id,
          status: "published",
          recitation_outcome: "اجتاز",
          general_notes: "synthetic",
        }).select().single(),
        "Evaluation",
      );
    }
    return { sid, path };
  }
  async function intent(l: Link, extra: Record<string, unknown> = {}) {
    const cid = id(), path = l.student_id + "/" + cid + ".m4a";
    paths.push(path);
    data(
      await db.from("upload_intents").insert({
        ...l,
        client_submission_id: cid,
        storage_path: path,
        expected_size_bytes: 64,
        duration_sec: 5,
        metadata_json: {},
        ...extra,
      }).select().single(),
      "Intent",
    );
    data(
      await bucket.upload(path, new Uint8Array(64), {
        contentType: "audio/mp4",
      }),
      "Intent bytes",
    );
    return { path, cid };
  }
  async function assignment(l: Link) {
    const aid = id();
    data(
      await db.from("recitation_assignments").insert({
        ...l,
        ...portion,
        id: aid,
        status: "submitted",
      }).select().single(),
      "Assignment",
    );
    return aid;
  }
  async function exists(path: string, present: boolean) {
    const [folder, name] = path.split("/");
    const list = data(
      await bucket.list(folder, { search: name }),
      "Storage listing",
    );
    check(
      list.some((o) => o.name === name) === present,
      "Storage presence " + present,
    );
    const r = await bucket.download(path);
    check(
      present ? r.data?.size === 64 : !!r.error,
      "Storage download " + present,
    );
  }
  async function row(table: string, key: string) {
    return data<Record<string, unknown>>(
      await db.from(table).select().eq("id", key).single(),
      table,
    );
  }
  async function cleanup() {
    if (paths.length) await bucket.remove(paths);
    for (const uid of users) await db.auth.admin.deleteUser(uid);
    data(await db.rpc("internal_recompute_storage_bytes"), "Accounting");
  }
  return {
    db,
    account,
    link,
    submission,
    intent,
    assignment,
    exists,
    row,
    cleanup,
    blob,
    bucket,
  };
}
