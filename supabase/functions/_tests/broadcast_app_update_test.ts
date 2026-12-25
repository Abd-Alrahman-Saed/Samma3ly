import { runBroadcastAppUpdate } from "../_shared/broadcast_app_update.ts";
import { Failure } from "../_shared/errors.ts";

function assert(ok: unknown, msg = "broadcast contract violated"): asserts ok {
  if (!ok) throw new Error(msg);
}

const secret = crypto.randomUUID();

function makeRequest(
  opts: {
    secretHeader?: string | null;
    method?: string;
    body?: string;
  } = {},
) {
  const method = opts.method ?? "POST";
  const headers: Record<string, string> = {
    "Content-Type": "application/json",
  };
  if (opts.secretHeader !== null) {
    headers["X-Cron-Secret"] = opts.secretHeader ?? secret;
  }
  return new Request("http://localhost/broadcast-app-update", {
    method,
    headers,
    body: method === "GET" ? undefined : (opts.body ?? JSON.stringify({ version: "v2.2.0" })),
  });
}

Deno.test("broadcast-app-update rejects missing/bad secret (401), non-POST (405), and invalid payloads (422)", async () => {
  let rpcCalls = 0;
  const deps = {
    callRpc: () => {
      rpcCalls++;
      return Promise.resolve({ version: "2.2.0", enqueued_count: 1 });
    },
  };

  // 401: missing, empty, wrong, or unconfigured secret
  for (const header of [null, "", "wrong-secret", crypto.randomUUID()]) {
    const res = await runBroadcastAppUpdate(
      makeRequest({ secretHeader: header }),
      secret,
      deps,
    );
    assert(res.status === 401, `Expected 401 for header=${String(header)}`);
  }
  assert(
    (await runBroadcastAppUpdate(makeRequest(), undefined, deps)).status === 401,
    "Expected 401 when server secret is undefined",
  );

  // 405: non-POST HTTP methods
  for (const method of ["GET", "PUT", "DELETE"]) {
    const res = await runBroadcastAppUpdate(makeRequest({ method }), secret, deps);
    assert(res.status === 405, `Expected 405 for method=${method}`);
  }

  // 422: invalid JSON, missing/invalid version, or invalid title_ar/body_ar
  const invalidBodies = [
    "{not-json",
    "[]",
    JSON.stringify({}),
    JSON.stringify({ version: "" }),
    JSON.stringify({ version: "   " }),
    JSON.stringify({ version: 220 }),
    JSON.stringify({ version: "v2.2" }),
    JSON.stringify({ version: "release-latest" }),
    JSON.stringify({ version: "2.2.0", title_ar: 123 }),
    JSON.stringify({ version: "2.2.0", title_ar: "أ".repeat(121) }),
    JSON.stringify({ version: "2.2.0", body_ar: "ب".repeat(301) }),
  ];
  for (const body of invalidBodies) {
    const res = await runBroadcastAppUpdate(makeRequest({ body }), secret, deps);
    assert(res.status === 422, `Expected 422 for body=${body}`);
  }

  assert(rpcCalls === 0, "RPC must never be called on rejected requests");
});

Deno.test("broadcast-app-update normalizes version, forwards optional copy, and handles idempotent re-runs", async () => {
  const seenVersions = new Set<string>();
  const calls: Array<{ name: string; body: Record<string, unknown> }> = [];

  const deps = {
    callRpc: (name: string, body: Record<string, unknown>) => {
      calls.push({ name, body });
      const version = String(body.p_version);
      const isNew = !seenVersions.has(version);
      seenVersions.add(version);
      return Promise.resolve({
        version,
        enqueued_count: isNew ? 42 : 0,
      });
    },
  };

  // First call with leading "v" and default copy
  const first = await runBroadcastAppUpdate(
    makeRequest({ body: JSON.stringify({ version: "v2.2.0" }) }),
    secret,
    deps,
  );
  assert(first.status === 200, "Expected 200 on valid broadcast");
  const firstJson = await first.json();
  assert(
    firstJson.status === "ok" &&
      firstJson.version === "2.2.0" &&
      firstJson.enqueued_count === 42,
    "Unexpected first broadcast response",
  );
  assert(
    calls[0].name === "internal_broadcast_app_update" &&
      calls[0].body.p_version === "2.2.0" &&
      calls[0].body.p_title_ar === null &&
      calls[0].body.p_body_ar === null,
    "Unexpected first RPC arguments",
  );

  // Second call for same version without leading "v" is idempotent (enqueued_count = 0)
  const second = await runBroadcastAppUpdate(
    makeRequest({
      body: JSON.stringify({
        version: "2.2.0",
        title_ar: "تحديث سمَّعلي v2.2.0",
        body_ar: "تحسينات في الأداء والإشعارات.",
      }),
    }),
    secret,
    deps,
  );
  assert(second.status === 200, "Expected 200 on idempotent re-run");
  const secondJson = await second.json();
  assert(
    secondJson.status === "ok" &&
      secondJson.version === "2.2.0" &&
      secondJson.enqueued_count === 0,
    "Expected idempotent enqueued_count=0 on duplicate version",
  );
  assert(
    calls[1].body.p_title_ar === "تحديث سمَّعلي v2.2.0" &&
      calls[1].body.p_body_ar === "تحسينات في الأداء والإشعارات.",
    "Expected custom Arabic title/body to be forwarded",
  );
});

Deno.test("broadcast-app-update maps RPC failures cleanly", async () => {
  const res = await runBroadcastAppUpdate(
    makeRequest({ body: JSON.stringify({ version: "2.2.0" }) }),
    secret,
    {
      callRpc: () => Promise.reject(new Failure(503, "UNAVAILABLE")),
    },
  );
  assert(res.status === 503, "Expected 503 on UNAVAILABLE failure");
  const body = await res.json();
  assert(body.code === "UNAVAILABLE", "Expected UNAVAILABLE error code");
});
