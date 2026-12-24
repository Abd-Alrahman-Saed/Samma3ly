import { check, data, fixture } from "./local.ts";

Deno.test("TS-011 physical lifecycle", async (t) => {
  const {
    db,
    account,
    link,
    submission,
    assignment,
    intent,
    exists,
    row,
    cleanup,
  } = fixture();
  try {
    const teacher = await account(true),
      student = await account(),
      other = await account();
    const l = await link(teacher.uid, student.uid);
    const withdraw = (submission_id: string) => ({
      action: "withdraw_submission",
      submission_id,
    });
    const terminate = { action: "terminate_link", link_id: l.link_id };
    const remove = {
      action: "delete_cloud_account",
      confirmation: "DELETE_CLOUD_ACCOUNT",
    };
    const graded = await submission(l, "evaluated");
    const pending = await submission(l, "in_review");
    const aid = await assignment(l);
    const first = await submission(l, "submitted", { assignment_id: aid });
    await t.step("Deny unrelated, late and unconfirmed actions", async () => {
      await other.action(terminate, 403);
      await student.action({ ...remove, confirmation: "" }, 422);
      for (const s of [graded, pending]) {
        check(
          (await student.action(withdraw(s.sid), 409)).code ===
            "ALREADY_IN_REVIEW",
          "Conflict",
        );
        await exists(s.path, true);
      }
      await teacher.action(withdraw(first.sid), 409);
      await exists(first.path, true);
    });
    await t.step("Withdraw under lock and restore assignment", async () => {
      const before = data(
        await db.rpc("internal_recompute_storage_bytes"),
        "Bytes",
      );
      await student.action(withdraw(first.sid));
      await exists(first.path, false);
      const s = await row("recitation_submissions", first.sid);
      check(
        s.status === "withdrawn" && s.audio_status === "deleted",
        "Withdrawn",
      );
      check(
        (await row("recitation_assignments", aid)).status === "assigned",
        "Assigned",
      );
      check(
        (await row("ops_heartbeat", "1")).cached_storage_bytes === before - 64,
        "Decrement",
      );
      await student.action(withdraw(first.sid), 409);
    });
    await t.step(
      "Resume a committed withdrawal after interrupted HTTP deletion",
      async () => {
        const repeat = await assignment(l);
        const s = await submission(l, "submitted", {
          assignment_id: repeat,
          parent_submission_id: graded.sid,
        });
        data(
          await db.rpc("internal_lifecycle", {
            p_actor: student.uid,
            p_action: "withdraw_submission",
            p_target: s.sid,
          }),
          "Prepare",
        );
        await exists(s.path, true);
        check(
          (await row("recitation_assignments", repeat)).status ===
            "needs_repeat",
          "Repeat",
        );
        await student.action(withdraw(s.sid));
        await exists(s.path, false);
      },
    );
    await t.step(
      "Concurrent start review and withdrawal have one winner",
      async () => {
        const s = await submission(l);
        const [r, w] = await Promise.all([
          teacher.client.rpc("rpc_start_submission_review", {
            p_submission_id: s.sid,
          }),
          student.client.functions.invoke("lifecycle-action", {
            body: withdraw(s.sid),
          }),
        ]);
        check(Boolean(r.error) !== Boolean(w.error), "Exclusive winner");
        const result = await row("recitation_submissions", s.sid);
        check(
          result.status === (r.error ? "withdrawn" : "in_review"),
          "Winning state",
        );
        await exists(s.path, !r.error);
      },
    );
    await t.step(
      "Terminate once, cancel open work and preserve published text",
      async () => {
        const open = await submission(l);
        const staged = await intent(l);
        await teacher.action(terminate);
        await teacher.action(terminate);
        for (const s of [open, pending]) {
          await exists(s.path, false);
          check(
            (await row("recitation_submissions", s.sid)).status === "cancelled",
            "Cancelled",
          );
        }
        await exists(staged.path, false);
        await exists(graded.path, true);
        check(
          (await row("recitation_assignments", aid)).status === "cancelled",
          "Cancelled assignment",
        );
        check(
          (await row("teacher_student_links", l.link_id)).ended_by ===
            teacher.uid,
          "Ended by",
        );
        check(
          data<{ general_notes: string }>(
            await db.from("recitation_evaluations").select().eq(
              "submission_id",
              graded.sid,
            ).single(),
            "Published",
          ).general_notes === "synthetic",
          "Text",
        );
        check(
          data(
            await db.from("notifications").select().eq(
              "recipient_id",
              student.uid,
            ).eq("type", "relationship_ended"),
            "Notifications",
          ).length === 1,
          "Notify once",
        );
      },
    );
    for (const actor of [other, teacher]) {
      await t.step(
        "Delete " + (actor === teacher ? "teacher" : "student") +
          " and all associated audio",
        async () => {
          const active = await link(
            teacher.uid,
            actor === teacher ? student.uid : other.uid,
          );
          const s = await submission(active), i = await intent(active);
          await actor.action(remove);
          await exists(s.path, false);
          await exists(i.path, false);
          if (actor === teacher) await exists(graded.path, false);
          const result = await db.auth.admin.getUserById(actor.uid);
          check(result.error?.status === 404, "Auth removed");
          check(
            !data(
              await db.from("profiles").select().eq("id", actor.uid),
              "Cascade",
            ).length,
            "Profile removed",
          );
          const bytes = (await row("ops_heartbeat", "1")).cached_storage_bytes;
          check(
            bytes ===
              data(
                await db.rpc("internal_recompute_storage_bytes"),
                "Recompute",
              ),
            "Account storage",
          );
        },
      );
    }
  } finally {
    await cleanup();
  }
});
