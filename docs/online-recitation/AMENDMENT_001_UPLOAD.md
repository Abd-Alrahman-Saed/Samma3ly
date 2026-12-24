# Amendment 001 — Signed resumable upload chunk size

OWNER-DELEGATED AUTONOMOUS DECISION, 2026-12-13. INDEPENDENT AI REVIEW passed at e0ffc10.
Applies to TS-001 §5, ADR-007, FR-030, T-010, T-022 and TS-010. Preserve the frozen history.

Use 6 MiB (6 × 1,024 × 1,024 bytes) per non-final TUS chunk instead of 2 MiB.
The final chunk carries the exact remainder. [Supabase Storage](https://supabase.com/docs/guides/storage/uploads/resumable-uploads)
currently requires this size. Keeping 2 MiB risks failed multipart completion.
Direct uploads remain limited to 6 MiB, total size to 10 MiB. Use the signed endpoint
and confirm the server offset via HEAD before resuming. No quota or access changes.

Edge handlers authenticate the bearer with Auth and derive the student identity from that response.
Service-only internal_prepare_upload and internal_upload_object keep quota decisions and object
version checks inside PostgreSQL without exposing the storage schema to clients.

## Authorization, retries and capacity

The active-intent predicate gates owner reads for resume. Ordinary authenticated writes
are denied even with a live intent. Storage validates the signed capability for PUT
and TUS. Integration tests must prove both paths, reject unsigned writes, and reject
replacement of finalized audio. Do not request upsert tokens.

Count other live reservations against each student's limits under the accounting
lock. Reserve up to the bucket's 10 MiB per open path, excluding bytes already
present. This can pause new transfers before 90% when uploads are in flight.
Recompute actual storage on completion to avoid double counting a staged object.
Retry the original ID and unchanged metadata. If object_present is true, finalize
before attempting another transfer. Failed validation quarantines the intent.
Retry finalize to complete interrupted deletion. T-013 must include failed
quarantines in orphan cleanup and coordinate expiration with renewed leases.
Regression evidence belongs to TS-009, TS-010 and the concurrent database test.

## Object generations after failed validation

For a failed intent whose quarantined bytes have been removed, the next
initiation keeps client_submission_id but returns a new path
`<student_uid>/<client_submission_id>-<random_uuid>.m4a`. This confines delayed
deletes to the old path. First attempts retain the TS-001 §5 path. Always use
the returned path, including for TUS. Never construct a replacement path on
the client. Orphan cleanup must compare exact object names and age, including
any obsolete generations. Verify with a delayed deletion after successful retry.
