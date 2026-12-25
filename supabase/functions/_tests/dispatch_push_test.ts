import { dispatch } from "../_shared/fcm_client.ts";

function decode(v: string) {
  return Uint8Array.from(
    atob(v.replaceAll("-", "+").replaceAll("_", "/")),
    (c) => c.charCodeAt(0),
  );
}

function assert(ok: unknown): asserts ok {
  if (!ok) throw new Error("push contract violated");
}

const secret = crypto.randomUUID();
const user = crypto.randomUUID();
const id = crypto.randomUUID();
const device = { id: crypto.randomUUID(), fcm_token: crypto.randomUUID() };
const peer = { id: crypto.randomUUID(), fcm_token: crypto.randomUUID() };
function request(header: string = secret, notification_id: string = id) {
  return new Request("http://localhost", {
    method: "POST",
    headers: { "X-Internal-Secret": header },
    body: JSON.stringify({
      notification_id,
      recipient_id: crypto.randomUUID(),
    }),
  });
}

Deno.test("internal authentication, bad ID and unconfigured Firebase stop before database access", async () => {
  let reads = 0;
  const db = () => {
    reads++;
    return Promise.resolve(Response.json([]));
  };
  for (const value of ["", "bad", crypto.randomUUID()]) {
    assert((await dispatch(request(value), secret, "{}", db)).status === 401);
  }
  assert((await dispatch(request(), undefined, "{}", db)).status === 401);
  assert(
    (await dispatch(request(secret, "bad"), secret, "{}", db)).status === 422,
  );
  const result = await dispatch(request(), secret, undefined, db);
  const body = await result.json();
  assert(
    result.status === 200 && body.status === "degraded" && body.sent === 0 &&
      reads === 0,
  );
});

const events = [
  "connection_requested",
  "connection_approved",
  "connection_rejected",
  "relationship_ended",
  "assignment_created",
  "submission_received",
  "evaluation_published",
  "evaluation_edited",
  "retake_requested",
  "pending_review_reminder",
  "audio_expiry_warning",
  "storage_quota_warning",
  "badge_earned",
  "memorization_reminder",
  "revision_reminder",
  "streak_warning",
  "teacher_evaluation_reminder",
  "teacher_pending_reminder",
  "teacher_achievement",
  "app_update_available",
];

Deno.test("verified RS256 assertions, private metadata, recipient scoping, pruning and partial outages", async () => {
  const pair = await crypto.subtle.generateKey(
    {
      name: "RSASSA-PKCS1-v1_5",
      hash: "SHA-256",
      modulusLength: 2048,
      publicExponent: new Uint8Array([1, 0, 1]),
    },
    true,
    ["sign", "verify"],
  );
  const key = new Uint8Array(
    await crypto.subtle.exportKey("pkcs8", pair.privateKey),
  );
  const config = JSON.stringify({
    client_email: "synthetic@example.invalid",
    project_id: "local-test",
    private_key: "-----BEGIN PRIVATE KEY-----\n" +
      btoa(String.fromCharCode(...key)) + "\n-----END PRIVATE KEY-----\n",
  });
  const eventsSeen = new Set<string>();
  const titles = new Set<string>();
  const oauth = "https://oauth2.googleapis.com/token";
  for (const type of events) {
    const systemEvent = type === "storage_quota_warning" ||
      type === "app_update_available";
    const paths: string[] = [];
    const pruned: unknown[] = [];
    const db = (path: string, options?: RequestInit) => {
      paths.push(path);
      if (path.includes("/notifications?")) {
        const useFallback = type === "storage_quota_warning";
        return Promise.resolve(Response.json([{
          type,
          recipient_id: user,
          entity_type: systemEvent ? "system" : "submission",
          entity_id: systemEvent ? null : id,
          title_ar: useFallback ? "   " : `إشعار ${type}: عمر خالد`,
          body_ar: useFallback
            ? ""
            : `حفظ جديد: صفحة 50 https://example.invalid/signed.m4a — بانتظار المراجعة.`,
        }]));
      }
      if (path.includes("/device_tokens?")) {
        return Promise.resolve(Response.json([device, peer]));
      }
      pruned.push(JSON.parse(String(options?.body)));
      return Promise.resolve(Response.json(type !== "relationship_ended"));
    };
    const calls: Request[] = [];
    const send = async (url: string, options: RequestInit) => {
      const req = new Request(url, options);
      calls.push(req);
      if (url === oauth) return Response.json({ access_token: "synthetic" });
      const { message } = await req.clone().json();
      if (message.token === peer.fcm_token) {
        return Response.json({ name: "delivered" });
      }
      if (type === "assignment_created") {
        throw new DOMException("timeout", "TimeoutError");
      }
      if (type === "submission_received") {
        return new Response(null, { status: 500 });
      }
      if (type === "evaluation_edited") {
        return Response.json({
          error: {
            status: "INVALID_ARGUMENT",
            details: [{ "@type": "type.googleapis.com/google.rpc.BadRequest" }],
          },
        }, { status: 400 });
      }
      const errorCode = type === "evaluation_published"
        ? "INVALID_ARGUMENT"
        : "UNREGISTERED";
      return Response.json({
        error: {
          details: [{
            "@type": "type.googleapis.com/google.firebase.fcm.v1.FcmError",
            errorCode,
          }],
        },
      }, { status: errorCode === "UNREGISTERED" ? 404 : 400 });
    };
    const res = await dispatch(request(), secret, config, db, send);
    const report = await res.json();
    assert(res.status === 200 && report.sent === 1);
    assert(
      paths[0].includes("notifications?id=eq." + id + "&") &&
        paths[1].includes("device_tokens?user_id=eq." + user + "&"),
    );
    assert(calls.length === 3 && calls[0].url === oauth);
    const assertion = (await calls[0].formData()).get("assertion") as string;
    const [header, claims, sig] = assertion.split(".");
    const data = JSON.parse(new TextDecoder().decode(decode(claims)));
    assert(
      data.aud === oauth &&
        data.scope === "https://www.googleapis.com/auth/firebase.messaging" &&
        data.exp - data.iat <= 3600 && data.exp > data.iat,
    );
    assert(
      await crypto.subtle.verify(
        "RSASSA-PKCS1-v1_5",
        pair.publicKey,
        decode(sig),
        new TextEncoder().encode(header + "." + claims),
      ),
    );
    for (const call of calls.slice(1)) {
      assert(
        call.url ===
            "https://fcm.googleapis.com/v1/projects/local-test/messages:send" &&
          call.headers.get("Authorization") === "Bearer synthetic",
      );
      const raw = await call.text();
      assert(!/https?:/.test(raw) && !raw.includes(user));
      const payload = JSON.parse(raw);
      const m = payload.message;
      assert(
        Object.keys(payload).length === 1 &&
          Object.keys(m).sort().join() === "android,data,notification,token" &&
          m.android.priority === "HIGH" &&
          m.android.notification.channel_id === "samma3ly_online_push" &&
          m.android.notification.sound === "default",
      );
      assert(
        m.data.type === type &&
          m.data.entity_type === (systemEvent ? "system" : "submission") &&
          m.data.entity_id === (systemEvent ? "" : id) &&
          Object.keys(m.data).length === 3,
      );
      assert(
        Object.keys(m.notification).length === 2 &&
          /[ء-ي]/.test(m.notification.title) &&
          /[ء-ي]/.test(m.notification.body),
      );
      if (type === "storage_quota_warning") {
        assert(
          m.notification.title === "تنبيه سعة التخزين السحابي (75%+)" &&
            m.notification.body === "افتح التطبيق لعرض التفاصيل",
        );
      } else {
        assert(
          m.notification.title.includes("عمر خالد") &&
            m.notification.body.includes("صفحة 50") &&
            !m.notification.body.includes("example.invalid"),
        );
      }
      titles.add(m.notification.title);
      eventsSeen.add(m.data.type);
    }
    if (
      ["assignment_created", "submission_received", "evaluation_edited"]
        .includes(type)
    ) {
      assert(
        report.status === "degraded" && report.failed === 1 &&
          pruned.length === 0,
      );
    } else {
      assert(
        paths[2] === "/rest/v1/rpc/internal_prune_device_token" &&
          pruned.length === 1,
      );
      assert(
        JSON.stringify(pruned[0]) ===
          JSON.stringify({
            p_id: device.id,
            p_user_id: user,
            p_token: device.fcm_token,
          }),
      );
      assert(report.pruned === (type === "relationship_ended" ? 0 : 1));
    }
    if (type === "submission_received") {
      const outage = await dispatch(
        request(),
        secret,
        config,
        db,
        (url) =>
          Promise.resolve(
            url === oauth
              ? Response.json({ access_token: "synthetic" })
              : Response.json({}, { status: 503 }),
          ),
      );
      const result = await outage.json();
      assert(
        outage.status === 200 && result.status === "degraded" &&
          result.failed === 2 && result.sent === 0 && pruned.length === 0,
      );
    }
  }
  assert(eventsSeen.size === 20 && titles.size === 20);
});
