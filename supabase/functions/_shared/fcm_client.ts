import { uuid } from "./auth.ts";
import { response } from "./errors.ts";
import { authorized } from "./internal.ts";
import { admin } from "./supabase_admin.ts";

const titles: Record<string, string> = {
  connection_requested: "طلب انضمام طالب جديد",
  connection_approved: "تم قبول طلب انضمامك للمعلم",
  connection_rejected: "تم رفض طلب الانضمام",
  relationship_ended: "تم إنهاء الارتباط",
  assignment_created: "مهمة تسميع جديدة من معلمك",
  submission_received: "تسميع صوتي جديد بانتظار التقييم",
  evaluation_published: "تم نشر تقييم تلاوتك",
  evaluation_edited: "تم تعديل تقييم تلاوتك",
  retake_requested: "مطلوب إعادة التسميع",
  pending_review_reminder: "لديك تسميعات بانتظار التقييم",
  audio_expiry_warning: "تنبيه: اقترب انتهاء صلاحية تسجيل صوتي",
  storage_quota_warning: "تنبيه سعة التخزين السحابي (75%+)",
  badge_earned: "مبارك! حصلت على شارة جديدة",
  memorization_reminder: "ورد الحفظ مستنيك يا نجم ⭐",
  revision_reminder: "مراجعة سريعة يا حافظ!",
  streak_warning: "إلحق الستريك بتاعك قبل ما يخلص!",
  teacher_evaluation_reminder: "يا أستاذنا! عندك تسميعات مستنية تقييمك",
  teacher_pending_reminder: "فيه تسميعات مستنية تقييمك يا أستاذ",
  teacher_achievement: "عاش يا أستاذ! خلصت كل التقييمات",
  app_update_available: "تحديث جديد لتطبيق سمَّعلي متاح الآن!",
};

const DEFAULT_PUSH_BODY = "افتح التطبيق لعرض التفاصيل";

function sanitizePushText(
  raw: unknown,
  fallback: string,
  maxLen: number,
): string {
  if (typeof raw !== "string") return fallback;
  const cleaned = raw
    .replace(/https?:\/\/\S+/gi, "")
    .replace(/\s+/g, " ")
    .trim();
  if (!cleaned) return fallback;
  return cleaned.length > maxLen ? cleaned.slice(0, maxLen) : cleaned;
}

type Transport = (url: string, options: RequestInit) => Promise<Response>;
const oauth = "https://oauth2.googleapis.com/token";
const encoder = new TextEncoder();
function base64url(bytes: Uint8Array) {
  return btoa(String.fromCharCode(...bytes)).replaceAll("+", "-").replaceAll(
    "/",
    "_",
  ).replace(/=+$/, "");
}
function encode(value: unknown) {
  return base64url(encoder.encode(JSON.stringify(value)));
}

async function credentials(config: string, send: Transport) {
  const { project_id, private_key, client_email } = JSON.parse(config);
  if (
    typeof project_id !== "string" || !/^[a-z0-9-]+$/.test(project_id) ||
    !client_email
  ) throw new Error("configuration");
  const der = atob(
    private_key.replace(/-----(BEGIN|END) PRIVATE KEY-----|\s/g, ""),
  );
  const key = await crypto.subtle.importKey(
    "pkcs8",
    Uint8Array.from(der, (c) => c.charCodeAt(0)),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const iat = Math.floor(Date.now() / 1000);
  const input = encode({ alg: "RS256", typ: "JWT" }) + "." + encode({
    iss: client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: oauth,
    iat,
    exp: iat + 3600,
  });
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    encoder.encode(input),
  );
  const res = await send(oauth, {
    method: "POST",
    redirect: "error",
    signal: AbortSignal.timeout(10000),
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: input + "." + base64url(new Uint8Array(signature)),
    }),
  });
  const token = (await res.json()).access_token;
  if (!res.ok || typeof token !== "string" || !token) throw new Error("oauth");
  return {
    url: "https://fcm.googleapis.com/v1/projects/" + project_id +
      "/messages:send",
    token,
  };
}

type FcmFailureInfo = {
  dead: boolean;
  reason: string;
};

async function inspectFcmError(res: Response): Promise<FcmFailureInfo> {
  let raw: Record<string, unknown> | null = null;
  try {
    raw = await res.json();
  } catch {
    return { dead: false, reason: `HTTP_${res.status}` };
  }
  const err = raw?.error as Record<string, unknown> | undefined;
  const fcmStatus = typeof err?.status === "string" ? err.status : "";
  const details = Array.isArray(err?.details) ? err.details : [];
  let fcmCode = "";
  for (const d of details) {
    if (
      d && typeof d === "object" &&
      (d as Record<string, unknown>)["@type"] ===
        "type.googleapis.com/google.firebase.fcm.v1.FcmError" &&
      typeof (d as Record<string, unknown>).errorCode === "string"
    ) {
      fcmCode = (d as Record<string, unknown>).errorCode as string;
      break;
    }
  }
  const dead = (res.status === 404 || res.status === 400) &&
    (fcmCode === "UNREGISTERED" || fcmCode === "INVALID_ARGUMENT");
  const reason = [
    `HTTP_${res.status}`,
    fcmStatus,
    fcmCode,
  ].filter((x) => x.length > 0).join(":");
  return { dead, reason };
}

type Device = { id: string; fcm_token: string };
export async function dispatch(
  req: Request,
  secret: string | undefined,
  config: string | undefined,
  db = admin,
  send: Transport = fetch,
) {
  if (!await authorized(req, "X-Internal-Secret", secret)) {
    return response({ code: "UNAUTHENTICATED" }, 401);
  }
  if (req.method !== "POST") return response({ code: "INVALID_REQUEST" }, 405);
  let id: string;
  try {
    id = uuid((await req.json()).notification_id);
  } catch {
    return response({ code: "INVALID_REQUEST" }, 422);
  }
  let sent = 0, pruned = 0, failed = 0;
  let lastError: string | undefined;
  try {
    if (!config) {
      lastError = "FIREBASE_CONFIG_MISSING";
      throw new Error("unconfigured");
    }
    const row = await db(
      "/rest/v1/notifications?id=eq." + id +
        "&select=recipient_id,type,title_ar,body_ar,entity_type,entity_id",
    );
    if (!row.ok) throw new Error("notification");
    const [event] = await row.json();
    if (!event) return response({ sent, pruned, failed });
    const user = uuid(event.recipient_id);
    const { type, entity_type, entity_id } = event;
    if (
      typeof type !== "string" || !Object.hasOwn(titles, type) ||
      !["link", "assignment", "submission", "evaluation", "system", "badge", null]
        .includes(entity_type)
    ) throw new Error("event");
    const notification = {
      title: sanitizePushText(event.title_ar, titles[type], 120),
      body: sanitizePushText(event.body_ar, DEFAULT_PUSH_BODY, 300),
    };
    const data = {
      type,
      entity_type: entity_type ?? "",
      entity_id: entity_id === null ? "" : uuid(entity_id),
    };
    let cursor = "";
    let client: Awaited<ReturnType<typeof credentials>> | undefined;
    const deadline = Date.now() + 90000;
    while (true) {
      if (Date.now() > deadline) throw new Error("timeout");
      const tokens = await db(
        "/rest/v1/device_tokens?user_id=eq." + user +
          "&select=id,fcm_token&order=id&limit=8" + cursor,
      );
      if (!tokens.ok) throw new Error("devices");
      const devices: Device[] = await tokens.json();
      if (!devices.length) break;
      const { url, token } = client ??= await credentials(config, send);
      await Promise.all(devices.map(async (device) => {
        try {
          const res = await send(url, {
            method: "POST",
            redirect: "error",
            signal: AbortSignal.timeout(10000),
            headers: {
              Authorization: "Bearer " + token,
              "Content-Type": "application/json",
            },
            body: JSON.stringify({
              message: {
                token: device.fcm_token,
                notification,
                data,
                android: {
                  priority: "HIGH",
                  notification: {
                    channel_id: "samma3ly_online_push",
                    sound: "default",
                    notification_priority: "PRIORITY_MAX",
                  },
                },
              },
            }),
          });
          if (res.ok) {
            await res.body?.cancel();
            sent++;
            return;
          }
          const info = await inspectFcmError(res);
          lastError = info.reason;
          if (!info.dead) {
            failed++;
            return;
          }
          const prune = await db("/rest/v1/rpc/internal_prune_device_token", {
            method: "POST",
            body: JSON.stringify({
              p_id: device.id,
              p_user_id: user,
              p_token: device.fcm_token,
            }),
          });
          if (!prune.ok) throw new Error("prune");
          if (await prune.json() === true) pruned++;
        } catch (err) {
          lastError ??= err instanceof Error ? err.name : "SEND_EXCEPTION";
          failed++;
        }
      }));
      if (devices.length < 8) break;
      cursor = "&id=gt." + uuid(devices[devices.length - 1].id);
    }
  } catch (err) {
    lastError ??= err instanceof Error ? err.message : "DISPATCH_ERROR";
    failed++;
  }
  if (failed) {
    console.warn(
      JSON.stringify({
        event: "push_degraded",
        sent,
        pruned,
        failed,
        last_error: lastError,
      }),
    );
  }
  return response({
    status: failed ? "degraded" : "ok",
    sent,
    pruned,
    failed,
    ...(lastError ? { last_error: lastError } : {}),
  });
}
