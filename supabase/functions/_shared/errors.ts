const messages: Record<string, string> = {
  UNAUTHENTICATED: "سجّل الدخول من جديد.",
  NO_ACTIVE_LINK: "لا يوجد ارتباط نشط بالمعلم.",
  ALREADY_IN_REVIEW: "لا يمكن سحب هذا التسميع.",
  ACCESS_DENIED: "غير مسموح بالوصول لهذا التسجيل.",
  AUDIO_EXPIRED: "انتهت صلاحية التسجيل.",
  INVALID_PORTION: "راجع نطاق الآيات المحدد.",
  INVALID_SIZE: "حجم التسجيل غير صالح أو يتجاوز الحد المسموح.",
  INVALID_DURATION: "مدة التسجيل خارج النطاق المسموح.",
  INVALID_AUDIO_FORMAT: "صيغة التسجيل غير صالحة.",
  QUOTA_DAILY: "وصلت إلى الحد اليومي للتسميع.",
  QUOTA_MONTHLY: "وصلت إلى حد التسميع خلال آخر ٣٠ يومًا.",
  QUOTA_PENDING: "لديك تسميعات تنتظر التقييم. انتظر مراجعتها أولًا.",
  QUOTA_EXCEEDED: "وصلت إلى الحد المسموح للتسميع.",
  STORAGE_CIRCUIT_BREAKER: "رفع التسجيلات متوقف مؤقتًا لامتلاء مساحة التخزين.",
  INTENT_NOT_FOUND: "طلب الرفع غير موجود أو انتهت صلاحيته.",
  OBJECT_NOT_FOUND: "لم يكتمل رفع التسجيل.",
  OBJECT_CHANGED: "تغير التسجيل. أعد المحاولة.",
  INTENT_CONFLICT: "بيانات الرفع لا تطابق الطلب السابق.",
  INVALID_ASSIGNMENT: "المهمة غير متاحة للتسميع.",
  INVALID_PARENT: "التسميع السابق غير متاح للإعادة.",
  INVALID_STATE: "لا يمكن تنفيذ هذا الإجراء في الحالة الحالية للتسميع.",
  INVALID_REQUEST: "راجع بيانات الطلب.",
  UNAVAILABLE: "الخدمة غير متاحة مؤقتًا. حاول مرة أخرى.",
};
export class Failure extends Error {
  constructor(readonly status: number, readonly code: string) {
    super(code);
  }
}
export function databaseFailure(message: string, finalizing = false): never {
  if (!Object.hasOwn(messages, message)) throw new Failure(503, "UNAVAILABLE");
  if (message.startsWith("QUOTA_")) {
    throw new Failure(429, finalizing ? "QUOTA_EXCEEDED" : message);
  }
  const status: Record<string, number> = {
    ACCESS_DENIED: 403,
    ALREADY_IN_REVIEW: 409,
    NO_ACTIVE_LINK: 403,
    INTENT_NOT_FOUND: 404,
    OBJECT_NOT_FOUND: 404,
    OBJECT_CHANGED: 409,
    INTENT_CONFLICT: 409,
    INVALID_STATE: 409,
    STORAGE_CIRCUIT_BREAKER: 503,
  };
  throw new Failure(status[message] ?? 422, message);
}
export function response(body: unknown, status = 200) {
  return Response.json(body, {
    status,
    headers: { "Cache-Control": "no-store" },
  });
}
export function errorResponse(error: unknown) {
  const { status, code } = error instanceof Failure
    ? error
    : new Failure(503, "UNAVAILABLE");
  return response({ code, message_ar: messages[code] }, status);
}
