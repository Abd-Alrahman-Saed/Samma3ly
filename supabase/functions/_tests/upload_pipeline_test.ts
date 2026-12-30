import { isM4a } from "../_shared/m4a_validator.ts";
import { createClient } from "@supabase/supabase-js";

// TS-010: disposable local stack only. Run serially because quotas use a singleton.
const base = "http://127.0.0.1:54321";
const MiB = 1024 * 1024;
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
function data<T>(
  result: { data: T | null; error: unknown },
  label: string,
): NonNullable<T> {
  check(!result.error && result.data != null, label);
  return result.data;
}

// Do not let failed requests include signed URLs or bearer tokens in diagnostics.
async function send(path: string, init: RequestInit) {
  try {
    const url = new URL(path, base);
    if (url.origin === base) {
      return await fetch(url, { ...init, redirect: "error" });
    }
  } catch { /* Redact network errors. */ }
  throw new Error("Local request failed or non-local URL returned");
}

type Body = Record<string, unknown>;
function field(body: Body, key: string) {
  const value = body[key];
  check(typeof value === "string" && value.length > 0, "Missing " + key);
  return value;
}

async function tusUpload(
  intent: Body,
  bytes: Uint8Array<ArrayBuffer>,
  replay = false,
) {
  const headers = {
    "Tus-Resumable": "1.0.0",
    "x-signature": field(intent, "token"),
  };
  const metadata = {
    bucketName: "recitations",
    objectName: field(intent, "storage_path"),
    contentType: "audio/mp4",
    cacheControl: "3600",
  };
  const created = await send(field(intent, "signed_upload_url"), {
    method: "POST",
    headers: {
      ...headers,
      "Upload-Length": String(bytes.length),
      "Upload-Metadata": Object.entries(metadata).map(([k, v]) =>
        k + " " + btoa(v)
      ).join(","),
    },
  });
  await created.body?.cancel();
  if (replay && [400, 403, 409].includes(created.status)) return;
  const location = created.headers.get("location");
  check(
    created.status === 201 && location,
    "TUS create HTTP " + created.status,
  );
  // Supabase requires 6 MiB non-final chunks. Recover the offset from the server.
  let offset = 0;
  for (const end of [6 * MiB, bytes.length]) {
    if (offset) {
      const head = await send(location, { method: "HEAD", headers });
      check(
        head.ok && head.headers.get("upload-offset") === String(offset),
        "TUS resume HEAD HTTP " + head.status,
      );
      offset = Number(head.headers.get("upload-offset"));
    }
    const patch = await send(location, {
      method: "PATCH",
      headers: {
        ...headers,
        "Content-Type": "application/offset+octet-stream",
        "Upload-Offset": String(offset),
      },
      body: bytes.subarray(offset, end),
    });
    await patch.body?.cancel();
    if (replay && [400, 403, 409].includes(patch.status)) return;
    check(
      patch.status === 204 &&
        patch.headers.get("upload-offset") === String(end),
      "TUS PATCH HTTP " + patch.status,
    );
    offset = end;
  }
  check(!replay, "Finalized TUS upload was replaceable");
}

// Two seconds of synthetic mono silence, encoded with PyAV AAC-LC at 24 kHz.
const silence = Uint8Array.from(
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
      "A4CAgCUAAQAEgICAF0AVAAAAAAB9AAAAAyoFgICABRMIVuUABoCAgAECAAAAIHN0dHMAAAAAAAAAAgAAAC8AAAQAAAAAAQAA" +
      "A4AAAAAcc3RzYwAAAAAAAAABAAAAAQAAADAAAAABAAAA1HN0c3oAAAAAAAAAAAAAADAAAAATAAAABAAAAAQAAAAEAAAABAAA" +
      "AAQAAAAEAAAABAAAAAQAAAAEAAAABAAAAAQAAAAEAAAABAAAAAQAAAAEAAAABAAAAAQAAAAEAAAABAAAAAQAAAAEAAAABAAA" +
      "AAQAAAAEAAAABAAAAAQAAAAEAAAABAAAAAQAAAAEAAAABAAAAAQAAAAEAAAABAAAAAQAAAAEAAAABAAAAAQAAAAEAAAABAAA" +
      "AAQAAAAEAAAABAAAAAQAAAAEAAAABAAAAAQAAAAUc3RjbwAAAAAAAAABAAAALAAAABpzZ3BkAQAAAHJvbGwAAAACAAAAAf//" +
      "AAAAHHNiZ3AAAAAAcm9sbAAAAAEAAAAwAAAAAQAAAGF1ZHRhAAAAWW1ldGEAAAAAAAAAIWhkbHIAAAAAAAAAAG1kaXJhcHBs" +
      "AAAAAAAAAAAAAAAALGlsc3QAAAAkqXRvbwAAABxkYXRhAAAAAQAAAABMYXZmNjMuMS4xMDI=",
  ),
  (c) => c.charCodeAt(0),
);

Deno.test("ftyp checks box bounds, brands and truncation", () => {
  const header = new Uint8Array(32);
  const view = new DataView(header.buffer);
  view.setUint32(0, 20);
  header.set(new TextEncoder().encode("ftypxxxx0000M4A "), 4);
  check(isM4a(header, 32), "Compatible brand");
  check(!isM4a(header.subarray(0, 15), 32), "Truncated box");
  check(!isM4a(header, 19), "Invalid total size");
  view.setUint32(0, 16);
  check(!isM4a(header, 32), "Brand outside declared box");
  header.set(new TextEncoder().encode("mp42"), 8);
  check(isM4a(header, 32), "Major brand");
  header[4] = 0;
  check(!isM4a(header, 32), "Invalid signature");
});

Deno.test("TS-010 local upload pipeline", async (t) => {
  const anon = Deno.env.get("SUPABASE_ANON_KEY");
  const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  check(
    Deno.env.get("SUPABASE_URL") === base && anon && service,
    "Local CLI environment required",
  );
  const admin = createClient(base, service, options);
  const bucket = admin.storage.from("recitations");
  const users: string[] = [];
  const paths: string[] = [];
  const initial = data<{ cached_storage_bytes: number; updated_at: string }>(
    await admin.from("ops_heartbeat").select("cached_storage_bytes,updated_at")
      .eq("id", 1).single(),
    "Read heartbeat",
  );

  async function account(teacher = false) {
    const email = crypto.randomUUID() + "@example.com";
    const password = crypto.randomUUID();
    const { data: { user }, error } = await admin.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
    });
    check(!error && user, "Create synthetic account");
    users.push(user.id);
    data(
      await admin.from("profiles").update({
        is_teacher: teacher,
        is_student: !teacher,
      }).eq("id", user.id).select().single(),
      "Activate profile",
    );
    const client = createClient(base, anon!, options);
    const { data: { session } } = await client.auth.signInWithPassword({
      email,
      password,
    });
    check(session, "Sign in synthetic account");
    return { id: user.id, jwt: session.access_token };
  }
  async function edge(
    name: string,
    jwt: string,
    body: Body,
    status = 200,
    code?: string,
  ) {
    const response = await send("/functions/v1/" + name, {
      method: "POST",
      headers: {
        apikey: anon!,
        "Authorization": "Bearer " + jwt,
        "Content-Type": "application/json",
      },
      body: JSON.stringify(body),
    });
    const result = await response.json().catch(() => null) as Body | null;
    check(
      response.status === status && result,
      name + " expected " + status + " got " + response.status,
    );
    if (status >= 400) {
      check(!code || result.code === code, name + " expected " + code);
      check(
        /\p{Script=Arabic}/u.test(field(result, "message_ar")),
        name + " Arabic error",
      );
      check(
        !("signed_url" in result || "token" in result ||
          "signed_upload_url" in result),
        "Credentials in denial response",
      );
    }
    return result;
  }

  try {
    const teacher = await account(true);
    const student = await account();
    const other = await account();
    const pair = { teacher_id: teacher.id, student_id: student.id };
    const link = data<{ id: string }>(
      await admin.from("teacher_student_links").insert({
        ...pair,
        status: "active",
      }).select("id").single(),
      "Create active link",
    );
    const request = (size = silence.length) => ({
      link_id: link.id,
      teacher_id: teacher.id,
      client_submission_id: crypto.randomUUID(),
      size_bytes: size,
      duration_sec: 2,
      recitation_type: "new_memorization",
      selection_mode: "surah_ayah",
      selection_meta: { portion_label_ar: "الفاتحة ١–٣" },
      segments: [{
        surah_id: 1,
        from_ayah: 1,
        to_ayah: 3,
        is_full_surah: false,
      }],
    });
    const start = (body: Body, status = 200, code?: string) =>
      edge("initiate-upload", student.jwt, body, status, code);
    const finalize = (id: string, status = 200, code?: string) =>
      edge(
        "finalize-submission",
        student.jwt,
        { client_submission_id: id },
        status,
        code,
      );
    const upload = async (bytes: Uint8Array<ArrayBuffer>) => {
      const body = request(bytes.length);
      const intent = await start(body);
      const path = student.id + "/" + body.client_submission_id + ".m4a";
      check(
        intent.storage_path === path && intent.already_finalized === false,
        "Scoped upload intent",
      );
      paths.push(path);
      const unsigned = await send("/storage/v1/object/recitations/" + path, {
        method: "POST",
        headers: {
          Authorization: "Bearer " + student.jwt,
          apikey: anon!,
          "Content-Type": "audio/mp4",
        },
        body: silence,
      });
      await unsigned.body?.cancel();
      check(
        [400, 403].includes(unsigned.status),
        "Unsigned upload must be denied",
      );
      if (bytes.length > 6 * MiB) {
        check(intent.upload_mode === "tus", "TUS expected");
        await tusUpload(intent, bytes);
      } else {
        check(intent.upload_mode === "direct", "Direct PUT expected");
        const put = await send(field(intent, "signed_upload_url"), {
          method: "PUT",
          headers: { "Content-Type": "audio/mp4" },
          body: bytes,
        });
        await put.body?.cancel();
        check(put.ok, "Direct PUT HTTP " + put.status);
      }
      return { body, path, intent };
    };

    await t.step(
      "Reject oversize, invalid duration, invalid ayah and wrong link",
      async () => {
        await edge("initiate-upload", anon!, request(), 401, "UNAUTHENTICATED");
        await start(request(10 * MiB + 1), 422, "INVALID_SIZE");
        await start({ ...request(), duration_sec: 1 }, 422, "INVALID_DURATION");
        await start(
          {
            ...request(),
            segments: [{ ...request().segments[0], to_ayah: 8 }],
          },
          422,
          "INVALID_PORTION",
        );
        await edge(
          "initiate-upload",
          other.jwt,
          request(),
          403,
          "NO_ACTIVE_LINK",
        );
      },
    );
    await t.step("Reject and delete a renamed executable", async () => {
      const fake = new Uint8Array(128);
      fake.set([0x4d, 0x5a]);
      const { body, path } = await upload(fake);
      const list = async () =>
        data(
          await bucket.list(student.id, { search: path.split("/")[1] }),
          "List synthetic upload",
        );
      check(
        (await list()).length === 1,
        "Fake upload missing before validation",
      );
      await finalize(body.client_submission_id, 422, "INVALID_AUDIO_FORMAT");
      check((await list()).length === 0, "Invalid object retained");
    });

    await t.step(
      "Retry after interruption between quarantine and deletion",
      async () => {
        const { body, path } = await upload(new Uint8Array(silence.length));
        const ids = {
          p_student_id: student.id,
          p_client_submission_id: body.client_submission_id,
        };
        const snapshot = data<Body>(
          await admin.rpc("internal_upload_object", ids),
          "Snapshot before quarantine",
        );
        data(
          await admin.rpc("internal_upload_object", {
            ...ids,
            p_reject_version: field(snapshot, "version"),
          }),
          "Quarantine",
        );
        await finalize(body.client_submission_id, 422, "INVALID_AUDIO_FORMAT");
        check(
          data(
            await bucket.list(student.id, { search: path.split("/")[1] }),
            "Check cleanup",
          ).length === 0,
          "Cleanup retry left an object",
        );
        const retry = await start(body);
        const replacement = field(retry, "storage_path");
        paths.push(replacement);
        check(
          replacement !== path &&
            replacement.startsWith(
              student.id + "/" + body.client_submission_id + "-",
            ),
          "Quarantined path reused",
        );
        const put = await send(field(retry, "signed_upload_url"), {
          method: "PUT",
          headers: { "Content-Type": "audio/mp4" },
          body: silence,
        });
        await put.body?.cancel();
        check(put.ok, "New generation upload");
        const result = await finalize(body.client_submission_id);
        check(!(await bucket.remove([path])).error, "Late deletion request");
        const saved = data(
          await bucket.download(replacement),
          "New generation lost after late delete",
        );
        check(saved.size === silence.length, "Replacement size");
        data(
          await admin.from("recitation_submissions").delete().eq(
            "id",
            field(result, "submission_id"),
          ).select("id").single(),
          "Remove recovery fixture before quota tests",
        );
      },
    );
    for (
      const [code, count, age, status] of [
        ["QUOTA_DAILY", 4, 0, "evaluated"],
        ["QUOTA_MONTHLY", 125, 2, "evaluated"],
      ] as const
    ) {
      await t.step(code + " at submission " + (count + 1), async () => {
        const rows = Array.from({ length: count }, () => ({
          ...pair,
          link_id: link.id,
          client_submission_id: crypto.randomUUID(),
          status,
          submitted_at: new Date(Date.now() - age * 86400000).toISOString(),
          recitation_type: "revision",
          selection_mode: "surah_ayah",
          portion_label_ar: "الفاتحة",
          audio_storage_path: student.id + "/" + crypto.randomUUID() + ".m4a",
          audio_size_bytes: 100,
          audio_duration_sec: 2,
          audio_expires_at: new Date(Date.now() + 86400000).toISOString(),
        }));
        const ids = rows.map((r) => r.client_submission_id);
        check(
          !(await admin.from("recitation_submissions").insert(rows)).error,
          "Seed quota",
        );
        try {
          await start(request(), 429, code);
        } finally {
          check(
            !(await admin.from("recitation_submissions").delete().in(
              "client_submission_id",
              ids,
            )).error,
            "Clean quota",
          );
        }
      });
    }
    await t.step("unlimited pending submissions allow 6th and 7th", async () => {
      const makeRow = (ageDays: number) => ({
        ...pair,
        link_id: link.id,
        client_submission_id: crypto.randomUUID(),
        status: "submitted",
        submitted_at: new Date(Date.now() - ageDays * 86400000).toISOString(),
        recitation_type: "revision",
        selection_mode: "surah_ayah",
        portion_label_ar: "الفاتحة",
        audio_storage_path: student.id + "/" + crypto.randomUUID() + ".m4a",
        audio_size_bytes: 100,
        audio_duration_sec: 2,
        audio_expires_at: new Date(Date.now() + 86400000).toISOString(),
      });
      // Seed 5 pending submissions from 2 days ago (so daily UTC limit is unaffected).
      const rows = Array.from({ length: 5 }, () => makeRow(2));
      const ids = rows.map((r) => r.client_submission_id);
      check(
        !(await admin.from("recitation_submissions").insert(rows)).error,
        "Seed 5 pending submissions",
      );
      const intentIds: string[] = [];
      try {
        // 6th pending submission should succeed.
        const sixthBody = request();
        intentIds.push(sixthBody.client_submission_id);
        await start(sixthBody, 200);
        // 7th pending submission should also succeed.
        const seventhBody = request();
        intentIds.push(seventhBody.client_submission_id);
        await start(seventhBody, 200);
      } finally {
        await admin.from("upload_intents").delete().in(
          "client_submission_id",
          intentIds,
        );
        check(
          !(await admin.from("recitation_submissions").delete().in(
            "client_submission_id",
            ids,
          )).error,
          "Clean pending quota fixture",
        );
      }
    });
    await t.step("90% circuit breaker at initiate and finalize", async () => {
      const { body } = await upload(silence);
      data(
        await admin.from("ops_heartbeat").update({
          cached_storage_bytes: 900000000,
        }).eq("id", 1).select().single(),
        "Set breaker",
      );
      try {
        await start(request(), 503, "STORAGE_CIRCUIT_BREAKER");
        await finalize(
          body.client_submission_id,
          503,
          "STORAGE_CIRCUIT_BREAKER",
        );
      } finally {
        data(
          await admin.from("ops_heartbeat").update(initial).eq("id", 1).select()
            .single(),
          "Restore breaker",
        );
      }
    });
    await t.step(
      "Signed TUS resumes after first chunk and finalizes",
      async () => {
        // Pad the valid M4A with an ISO BMFF free-space box to cross 6 MiB.
        const bytes = new Uint8Array(7 * MiB);
        bytes.set(silence);
        new DataView(bytes.buffer).setUint32(
          silence.length,
          bytes.length - silence.length,
        );
        bytes.set(new TextEncoder().encode("free"), silence.length + 4);
        const { body, path, intent } = await upload(bytes);
        const result = await finalize(body.client_submission_id);
        const replacement = bytes.slice();
        replacement[0] = 1;
        await tusUpload(intent, replacement, true);
        const saved = data(
          await bucket.download(path),
          "Read after TUS replay",
        );
        check(
          new Uint8Array(await saved.slice(0, 1).arrayBuffer())[0] === bytes[0],
          "TUS replay changed audio",
        );
        const row = data<
          { audio_size_bytes: number; audio_storage_path: string }
        >(
          await admin.from("recitation_submissions").select(
            "audio_size_bytes,audio_storage_path",
          ).eq("id", field(result, "submission_id")).single(),
          "Fetch TUS submission",
        );
        check(
          row.audio_size_bytes === bytes.length &&
            row.audio_storage_path === path,
          "TUS path or size mismatch",
        );
      },
    );

    await t.step(
      "Direct M4A, retries, access, TTL, termination and expiry",
      async () => {
        const { body, intent } = await upload(silence);
        const id = body.client_submission_id;
        await edge(
          "finalize-submission",
          other.jwt,
          { client_submission_id: id },
          404,
          "INTENT_NOT_FOUND",
        );
        const [first, second] = await Promise.all([finalize(id), finalize(id)]);
        const submission_id = field(first, "submission_id");
        const replay = await send(field(intent, "signed_upload_url"), {
          method: "PUT",
          headers: { "Content-Type": "audio/mp4", "x-upsert": "true" },
          body: new Uint8Array(64),
        });
        await replay.body?.cancel();
        check(
          [400, 403, 409].includes(replay.status),
          "Signed upload must not overwrite finalized audio",
        );
        check(
          second.submission_id === submission_id,
          "Concurrent finalize must converge",
        );
        check(
          (await finalize(id)).submission_id === submission_id,
          "Repeated finalize",
        );
        const retry = await start(body);
        check(
          retry.already_finalized === true &&
            retry.submission_id === submission_id,
          "Retry after lost response",
        );
        const row = data<
          {
            id: string;
            status: string;
            recitation_submission_segments: Array<
              { surah_id: number; from_ayah: number; to_ayah: number }
            >;
          }
        >(
          await admin.from("recitation_submissions").select(
            "id,status,recitation_submission_segments(surah_id,from_ayah,to_ayah)",
          ).eq("client_submission_id", id).single(),
          "Single submission",
        );
        const segments = row.recitation_submission_segments;
        check(
          row.id === submission_id && row.status === "submitted" &&
            segments.length === 1 && segments[0].surah_id === 1 &&
            segments[0].from_ayah === 1 && segments[0].to_ayah === 3,
          "Stored canonical segments",
        );
        data(
          await admin.from("notifications").select("id").eq(
            "entity_id",
            submission_id,
          ).eq("type", "submission_received").eq("recipient_id", teacher.id)
            .single(),
          "One notification",
        );
        const audio = (jwt: string, status = 200, code?: string) =>
          edge("get-audio-url", jwt, { submission_id }, status, code);
        await audio(other.jwt, 403, "ACCESS_DENIED");
        for (const jwt of [student.jwt, teacher.jwt]) {
          const response = await audio(jwt);
          check(response.expires_in === 600, "Signed URL lifetime");
          const signed = field(response, "signed_url");
          const download = await send(signed, { method: "GET" });
          const actual = new Uint8Array(await download.arrayBuffer());
          check(
            download.ok && actual.length === silence.length &&
              actual.every((v, i) => v === silence[i]),
            "Signed M4A playback bytes",
          );
        }
        data(
          await admin.from("teacher_student_links").update({
            status: "ended",
            ended_at: new Date().toISOString(),
          }).eq("id", link.id).select().single(),
          "End link",
        );
        await audio(teacher.jwt, 403, "ACCESS_DENIED");
        await audio(student.jwt);
        data(
          await admin.from("recitation_submissions").update({
            audio_status: "expired",
          }).eq("id", submission_id).select().single(),
          "Expire audio",
        );
        await audio(student.jwt, 410, "AUDIO_EXPIRED");
      },
    );
  } finally {
    const failures: string[] = [];
    if (paths.length && (await bucket.remove(paths)).error) {
      failures.push("storage");
    }
    for (const user of users.reverse()) {
      if ((await admin.auth.admin.deleteUser(user)).error) {
        failures.push("auth");
      }
    }
    if ((await admin.from("ops_heartbeat").update(initial).eq("id", 1)).error) {
      failures.push("heartbeat");
    }
    check(
      failures.length === 0,
      "Fixture cleanup failed: " + failures.join(", "),
    );
  }
});
