-- Update per-student audio recording recitation quotas (DEC-010 amendment, 2026-12-27):
--   - max_submissions_per_day: 3 -> 4 (UTC day)
--   - max_submissions_per_30d: 25 -> 125 (rolling 30-day window preserved)
--
-- Leaves table schema, RLS policies, pending cap (5), audio size/duration limits,
-- storage circuit breaker (75%/90%), retention policy, streak calculations, and all
-- historical recitation_submissions records unchanged.

ALTER TABLE public.quota_config
  ALTER COLUMN max_submissions_per_day SET DEFAULT 4,
  ALTER COLUMN max_submissions_per_30d SET DEFAULT 125;

UPDATE public.quota_config
SET
  max_submissions_per_day = 4,
  max_submissions_per_30d = 125,
  updated_at = now()
WHERE id = 1;
