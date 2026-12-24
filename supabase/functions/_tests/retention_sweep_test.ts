import { runRetentionSweep } from "../_shared/retention_runner.ts";
import { base, check, data, days, fixture } from "./local.ts";

const secret = crypto.randomUUID();
const hoursAgo = (h: number) =>
  new Date(Date.now() - h * 3600000).toISOString();

function sweepRequest(
  header: string | null = secret,
  method = "POST",
  body = "{}",
) {
  const headers: Record<string, string> = {
    "Content-Type": "application/json",
  };
  if (header !== null) headers["X-Cron-Secret"] = header;
  return new Request("http://localhost/retention-sweep", {
    method,
    headers,
    body: method === "POST" ? body : undefined,
  });
}

Deno.test("TS-013 retention-sweep auth, expiry, reminders, orphans, 75% warning and partial failure", async (t) => {
  const {
    db,
    account,
    link,
    submission,
    intent,
    assignment,
    exists,
    row,
    cleanup,
  } = fixture();

  const originalLimit = (await row("quota_config", "1"))
    .storage_limit_bytes as number;

  try {
    const teacher = await account(true);
    const student = await account();
    const operator = await account(true);
    data(
      await db.from("profiles").update({ is_operator: true }).eq(
        "id",
        operator.uid,
      ).select().single(),
      "Operator flag",
    );
    const l = await link(teacher.uid, student.uid);

    await t.step(
      "Reject missing/bad X-Cron-Secret and bad HTTP method",
      async () => {
        for (const bad of [null, "", "wrong", crypto.randomUUID()]) {
          const res = await runRetentionSweep(sweepRequest(bad), secret);
          check(res.status === 401, "Expected 401 for bad secret");
        }
        const unconfigured = await runRetentionSweep(sweepRequest(), undefined);
        check(unconfigured.status === 401, "Expected 401 when secret unset");

        const wrongMethod = await runRetentionSweep(
          sweepRequest(secret, "GET"),
          secret,
        );
        check(wrongMethod.status === 405, "Expected 405 for GET");

        // Also verify live local Edge endpoint denies unauthenticated requests.
        const liveRes = await fetch(base + "/functions/v1/retention-sweep", {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            "X-Cron-Secret": "invalid",
          },
          body: "{}",
        });
        await liveRes.body?.cancel();
        check(liveRes.status === 401, "Live endpoint expected 401");
      },
    );

    const evalExpired = await submission(l, "evaluated", {
      audio_expires_at: days(1),
      evaluated_at: days(15),
    });
    const evalFresh = await submission(l, "evaluated", {
      audio_expires_at: days(-10),
      evaluated_at: days(4),
    });

    const aidPrimary = await assignment(l);
    const unevalExpired = await submission(l, "submitted", {
      assignment_id: aidPrimary,
      submitted_at: days(61),
      audio_expires_at: days(1),
    });

    const aidRetake = await assignment(l);
    const retakeExpired = await submission(l, "in_review", {
      assignment_id: aidRetake,
      parent_submission_id: evalFresh.sid,
      submitted_at: days(61),
      audio_expires_at: days(1),
    });

    const rem7 = await submission(l, "submitted", {
      submitted_at: days(8),
      audio_expires_at: days(-52),
    });
    const rem14 = await submission(l, "submitted", {
      submitted_at: days(15),
      audio_expires_at: days(-45),
    });
    const rem45 = await submission(l, "in_review", {
      submitted_at: days(46),
      audio_expires_at: days(-14),
    });

    const orphanIntent = await intent(l, {
      status: "uploading",
      expires_at: hoursAgo(1),
      created_at: hoursAgo(25),
    });
    const failedIntent = await intent(l, {
      status: "failed",
      expires_at: hoursAgo(1),
      created_at: hoursAgo(2),
    });
    const activeIntent = await intent(l, {
      status: "uploading",
      expires_at: days(-1),
    });

    await t.step(
      "Purge expired evaluated/unevaluated/orphan audio, preserve text, revert assignments, send reminders",
      async () => {
        const res = await runRetentionSweep(sweepRequest(), secret);
        check(res.status === 200, "Sweep HTTP 200");
        const report = await res.json();
        check(report.status === "ok", "Sweep status ok");
        check(report.evaluated_expired === 1, "Evaluated expired count");
        check(report.unevaluated_expired === 2, "Unevaluated expired count");
        check(report.reminders_sent === 3, "Reminders sent count");
        check(report.orphans_queued >= 2, "Orphans queued count");
        check(report.deleted_objects >= 5, "Deleted objects count");
        check(report.delete_errors === 0, "Zero delete errors");

        // Evaluated expired: audio gone, evaluation text 100% preserved.
        await exists(evalExpired.path, false);
        const evalRow = await row("recitation_submissions", evalExpired.sid);
        check(
          evalRow.status === "evaluated" && evalRow.audio_status === "expired",
          "Evaluated audio expired",
        );
        const evalText = data<{ general_notes: string }>(
          await db.from("recitation_evaluations").select().eq(
            "submission_id",
            evalExpired.sid,
          ).single(),
          "Preserved eval",
        );
        check(evalText.general_notes === "synthetic", "Eval text preserved");
        await exists(evalFresh.path, true);

        // Unevaluated expired: audio gone, assignments reverted, both parties notified.
        await exists(unevalExpired.path, false);
        await exists(retakeExpired.path, false);
        check(
          (await row("recitation_submissions", unevalExpired.sid)).status ===
            "expired",
          "Uneval status expired",
        );
        check(
          (await row("recitation_assignments", aidPrimary)).status ===
            "assigned",
          "Primary assignment reverted to assigned",
        );
        check(
          (await row("recitation_assignments", aidRetake)).status ===
            "needs_repeat",
          "Retake assignment reverted to needs_repeat",
        );
        const expiredNotifs = data(
          await db.from("notifications").select().eq(
            "entity_id",
            unevalExpired.sid,
          )
            .eq("type", "audio_expiry_warning"),
          "Expired notifications",
        );
        check(
          expiredNotifs.length === 2,
          "Both parties notified on 60d expiry",
        );

        // Reminders idempotent: stage updated to 7, 14, 45.
        check(
          (await row("recitation_submissions", rem7.sid)).reminder_stage === 7,
          "Stage 7",
        );
        check(
          (await row("recitation_submissions", rem14.sid)).reminder_stage ===
            14,
          "Stage 14",
        );
        check(
          (await row("recitation_submissions", rem45.sid)).reminder_stage ===
            45,
          "Stage 45",
        );
        const warn45 = data(
          await db.from("notifications").select().eq("entity_id", rem45.sid).eq(
            "type",
            "audio_expiry_warning",
          ),
          "Day 45 warnings",
        );
        check(warn45.length === 2, "Both parties notified at day 45");

        // Orphans & failed intents cleaned; active intent untouched.
        await exists(orphanIntent.path, false);
        await exists(failedIntent.path, false);
        await exists(activeIntent.path, true);
        const orphanRow = data<{ status: string }>(
          await db.from("upload_intents").select("status").eq(
            "client_submission_id",
            orphanIntent.cid,
          ).single(),
          "Orphan intent status",
        );
        check(orphanRow.status === "expired", "Orphan marked expired");

        // Re-running sweep is idempotent (0 new expiries or reminders).
        const second = await (await runRetentionSweep(sweepRequest(), secret))
          .json();
        check(
          second.evaluated_expired === 0 && second.unevaluated_expired === 0 &&
            second.reminders_sent === 0,
          "Idempotent second run",
        );
      },
    );

    await t.step(
      "Reminder batching does not starve newer submissions behind already-reminded rows",
      async () => {
        const newerDue = await submission(l, "submitted", {
          submitted_at: days(7.5),
          audio_expires_at: days(-52.5),
        });
        const res = await runRetentionSweep(
          sweepRequest(secret, "POST", JSON.stringify({ batch_limit: 1 })),
          secret,
        );
        check(res.status === 200, "Batch limit 1 sweep HTTP 200");
        const report = await res.json();
        check(report.reminders_sent === 1, "Newer due submission reminded");
        check(
          (await row("recitation_submissions", newerDue.sid))
            .reminder_stage === 7,
          "Newer submission advanced to stage 7 despite older stage-7/14 rows",
        );
      },
    );

    await t.step(
      "Trigger daily-deduped 75% storage warning for operators",
      async () => {
        // Lower storage_limit_bytes so remaining test blobs exceed 75%.
        data(
          await db.from("quota_config").update({ storage_limit_bytes: 100 }).eq(
            "id",
            1,
          ).select().single(),
          "Lower limit",
        );
        const first = await (await runRetentionSweep(sweepRequest(), secret))
          .json();
        check(
          first.warning_threshold_reached === true &&
            first.storage_warning_sent === true,
          "First 75% warning sent",
        );
        const second = await (await runRetentionSweep(sweepRequest(), secret))
          .json();
        check(
          second.warning_threshold_reached === true &&
            second.storage_warning_sent === false,
          "Second 75% warning deduped same day",
        );
        const hb = await row("ops_heartbeat", "1");
        check(
          Boolean(hb.last_sweep_at) && Boolean(hb.last_warning_sent_at),
          "Heartbeat updated",
        );
      },
    );

    await t.step(
      "Single-object delete error logs partial status and retries next run",
      async () => {
        data(
          await db.from("quota_config").update({
            storage_limit_bytes: originalLimit,
          }).eq("id", 1).select().single(),
          "Restore limit",
        );
        const failOne = await submission(l, "evaluated", {
          audio_expires_at: days(1),
        });
        const okOne = await submission(l, "evaluated", {
          audio_expires_at: days(1),
        });
        const partialRes = await runRetentionSweep(sweepRequest(), secret, {
          callRpc: async (name, body) => {
            const r = await db.rpc(name, body);
            if (r.error) throw new Error(r.error.message);
            return r.data;
          },
          deletePath: async (p) => {
            if (p === failOne.path) throw new Error("simulated storage glitch");
            const r = await db.storage.from("recitations").remove([p]);
            if (r.error) throw new Error(r.error.message);
          },
        });
        const partial = await partialRes.json();
        check(
          partial.status === "partial" && partial.delete_errors === 1 &&
            partial.deleted_objects === 1,
          "Partial deletion without aborting batch",
        );
        await exists(okOne.path, false);
        await exists(failOne.path, true);

        // Next run retries failOne and cleans it cleanly.
        const retry = await (await runRetentionSweep(sweepRequest(), secret))
          .json();
        check(
          retry.status === "ok" && retry.deleted_objects === 1 &&
            retry.delete_errors === 0,
          "Retry succeeded",
        );
        await exists(failOne.path, false);
      },
    );
  } finally {
    await db.from("quota_config").update({
      storage_limit_bytes: originalLimit,
    }).eq("id", 1);
    await cleanup();
  }
});
