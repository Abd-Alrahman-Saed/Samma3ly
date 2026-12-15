-- Hosted Supabase (Postgres 17) does not implicitly grant table SELECT to
-- service_role on tables created by migrations. Edge Functions (get-audio-url,
-- dispatch-push) query these four tables over PostgREST as service_role.
GRANT SELECT ON
  public.recitation_submissions,
  public.teacher_student_links,
  public.notifications,
  public.device_tokens
TO service_role;
