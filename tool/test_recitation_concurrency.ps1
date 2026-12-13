#Requires -Version 7.0
# Run from this checkout after the local Supabase migrations and pgTAP tests.
# Independent psql sessions coordinate via observed PostgreSQL locks.
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$container = 'supabase_db_samma3ly-local'
$config = Get-Content -Raw (Join-Path $PSScriptRoot '../supabase/config.toml')
$endpoint = docker context inspect --format '{{.Endpoints.docker.Host}}'
if ($env:DOCKER_HOST) { $endpoint = $env:DOCKER_HOST }
if ($LASTEXITCODE -ne 0 -or $endpoint -notmatch '^(npipe|unix)://' -or
    $config -notmatch '(?m)^project_id = "samma3ly-local"\s*$') {
    throw 'This test requires the local Samma3ly Docker project.'
}
$db = docker inspect --type container --format '{{.Id}} {{.Name}} {{.State.Running}}' $container
if ($LASTEXITCODE -ne 0 -or $db -notmatch "^([a-f0-9]{64}) /$container true$") {
    throw 'The local Samma3ly database is not running.'
}
# Pin the verified container so a concurrent stack restart cannot redirect writes.
$containerId = $Matches[1]
$run = [guid]::NewGuid().ToString('N')
$sessions = [System.Collections.Generic.List[object]]::new()

function Start-RecitationSession([string]$Name, [string]$Sql, [switch]$Hold) {
    $start = [System.Diagnostics.ProcessStartInfo]::new()
    $start.FileName = 'docker'
    $start.Arguments = "exec -i $containerId psql -XqAt -v ON_ERROR_STOP=1 -v VERBOSITY=verbose -U postgres -d postgres"
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardInput = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $start.StandardInputEncoding = [System.Text.UTF8Encoding]::new($false)
    $process = [System.Diagnostics.Process]::Start($start)
    $session = [pscustomobject]@{
        Name = $Name
        Process = $process
        Output = $process.StandardOutput.ReadToEndAsync()
        Errors = $process.StandardError.ReadToEndAsync()
    }
    $sessions.Add($session)
    $process.StandardInput.WriteLine("SET application_name = '$run-$Name';")
    $process.StandardInput.WriteLine("SET statement_timeout = '30s'; SET idle_in_transaction_session_timeout = '30s';")
    $process.StandardInput.WriteLine($Sql)
    if (-not $Hold) { $process.StandardInput.Close() }
    return $session
}

function Complete-RecitationSession($Session, [switch]$Commit) {
    $process = $Session.Process
    if ($Commit) {
        $process.StandardInput.WriteLine('COMMIT;')
        $process.StandardInput.Close()
    }
    if (-not $process.WaitForExit(35000)) { throw "Timeout in $($Session.Name)" }
    $errors = $Session.Errors.GetAwaiter().GetResult()
    if ($process.ExitCode -eq 0) { return $Session.Output.GetAwaiter().GetResult().Trim() }
    if ($process.ExitCode -eq 3 -and $errors -match 'ERROR:\s+([A-Z0-9]{5}):\s+([^\r\n]+)') {
        if ($Session.Name -eq 'note' -and $Matches[1] -eq '42501') { return '42501' }
        if ($Session.Name.StartsWith('upload') -and $Matches[1] -eq 'P0001' -and $Matches[2] -eq 'QUOTA_DAILY') {
            return 'QUOTA_DAILY'
        }
        throw "Unexpected SQLSTATE $($Matches[1]) in $($Session.Name): $($Matches[2])"
    }
    throw "Docker/psql failed in $($Session.Name) (exit $($process.ExitCode))."
}

function Invoke-RecitationSql([string]$Sql) {
    Complete-RecitationSession (Start-RecitationSession 'control' $Sql)
}

function Wait-RecitationCondition([string]$Sql, [string]$Description) {
    $timer = [System.Diagnostics.Stopwatch]::StartNew()
    while ($timer.Elapsed.TotalSeconds -lt 15) {
        if ((Invoke-RecitationSql $Sql) -eq 't') { return }
        Start-Sleep -Milliseconds 100
    }
    throw "Missing concurrency evidence: $Description"
}

$teacher = [guid]::NewGuid()
$student = [guid]::NewGuid()
$uploader = [guid]::NewGuid()
$link = [guid]::NewGuid()
$uploadLink = [guid]::NewGuid()
$submission = [guid]::NewGuid()
$evaluation = [guid]::NewGuid()
$teacherAuth = @"
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claims = '{"sub":"$teacher","role":"authenticated"}';
"@

try {
    # The second student has no submissions or prior reservations.
    Invoke-RecitationSql @"
BEGIN;
INSERT INTO auth.users (id, raw_user_meta_data)
SELECT uid, jsonb_build_object('test_run','$run')
FROM unnest(ARRAY['$teacher','$student','$uploader']::uuid[]) uid;
UPDATE public.profiles SET is_teacher = true WHERE id = '$teacher';
UPDATE public.profiles SET is_student = true WHERE id IN ('$student','$uploader');
INSERT INTO public.teacher_student_links(id,teacher_id,student_id,status) VALUES
  ('$link','$teacher','$student','active'), ('$uploadLink','$teacher','$uploader','active');
INSERT INTO public.recitation_submissions(id,client_submission_id,teacher_id,student_id,link_id,
  status,recitation_type,selection_mode,portion_label_ar,audio_storage_path,audio_size_bytes,
  audio_duration_sec,audio_expires_at)
VALUES ('$submission',gen_random_uuid(),'$teacher','$student','$link','in_review',
  'revision','full_surah','الفاتحة','$student/$submission.m4a',64,5,now()+interval '60 days');
INSERT INTO public.recitation_evaluations(id,submission_id,teacher_id,student_id)
VALUES ('$evaluation','$submission','$teacher','$student');
COMMIT;
"@

    # A valid draft note can be written by this teacher before publication.
    Invoke-RecitationSql @"
BEGIN;
$teacherAuth
INSERT INTO public.evaluation_timestamp_notes(evaluation_id,timestamp_ms,note_text)
VALUES ('$evaluation',100,'control');
ROLLBACK;
"@
    $publisher = Start-RecitationSession 'publisher' -Hold -Sql @"
BEGIN;
$teacherAuth
SELECT public.rpc_publish_evaluation('$submission','اجتاز')->>'evaluation_id';
"@
    Wait-RecitationCondition @"
SELECT EXISTS (SELECT FROM pg_stat_activity WHERE application_name = '$run-publisher'
  AND state = 'idle in transaction' AND query LIKE '%rpc_publish_evaluation%');
"@ 'publication in an open transaction'
    $note = Start-RecitationSession 'note' @"
BEGIN;
$teacherAuth
INSERT INTO public.evaluation_timestamp_notes(evaluation_id,timestamp_ms,note_text)
VALUES ('$evaluation',100,'late note');
COMMIT;
"@
    Wait-RecitationCondition @"
SELECT EXISTS (SELECT FROM pg_stat_activity n JOIN pg_stat_activity p
  ON p.pid = ANY(pg_blocking_pids(n.pid))
  WHERE n.application_name = '$run-note' AND p.application_name = '$run-publisher');
"@ 'late note writer blocked by publisher'
    if ((Complete-RecitationSession $publisher -Commit) -ne $evaluation.ToString()) {
        throw 'Unexpected published evaluation.'
    }
    if ((Complete-RecitationSession $note) -ne '42501') { throw 'Late draft note was not rejected.' }
    $published = Invoke-RecitationSql @"
SELECT status = 'published' AND NOT EXISTS (SELECT FROM public.evaluation_timestamp_notes
  WHERE evaluation_id = '$evaluation') FROM public.recitation_evaluations WHERE id = '$evaluation';
"@
    if ($published -ne 't') { throw 'Published note set changed.' }
    Write-Output 'PASS: concurrent draft note denied (42501), publication unchanged.'

    # Release all four clients from one barrier. Shared locks are compatible
    # with one another, so the barrier cannot serialize the RPCs under test.
    $gate = Start-RecitationSession 'gate' -Hold -Sql @"
BEGIN;
SELECT pg_advisory_xact_lock(hashtextextended('$run',0));
"@
    Wait-RecitationCondition @"
SELECT EXISTS (SELECT FROM pg_stat_activity a JOIN pg_locks l ON l.pid = a.pid
  WHERE a.application_name = '$run-gate' AND l.locktype = 'advisory' AND l.granted);
"@ 'exclusive start barrier'
    $workers = foreach ($i in 1..4) {
        $clientId = [guid]::NewGuid()
        Start-RecitationSession "upload$i" @"
BEGIN;
SELECT pg_advisory_xact_lock_shared(hashtextextended('$run',0));
SET LOCAL ROLE service_role;
SELECT public.internal_prepare_upload('$uploader','$clientId',64,5,
  '{"teacher_id":"$teacher","link_id":"$uploadLink","recitation_type":"revision",
    "selection_mode":"full_surah","selection_meta":{"portion_label_ar":"الفاتحة"},
    "segments":[{"segment_order":1,"surah_id":1,"from_ayah":1,"to_ayah":7,"is_full_surah":true}]}'
  )->>'already_finalized';
COMMIT;
"@
    }
    Wait-RecitationCondition @"
SELECT count(*) = 4 FROM pg_stat_activity w JOIN pg_stat_activity g
  ON g.pid = ANY(pg_blocking_pids(w.pid))
  WHERE w.application_name LIKE '$run-upload%' AND g.application_name = '$run-gate';
"@ 'four concurrent prepare requests at the barrier'
    $null = Complete-RecitationSession $gate -Commit
    $results = foreach ($worker in $workers) { Complete-RecitationSession $worker }
    $stored = Invoke-RecitationSql @"
SELECT count(DISTINCT client_submission_id) FROM public.upload_intents
WHERE student_id = '$uploader' AND status = 'uploading';
"@
    if (@($results -eq 'false').Count -ne 3 -or @($results -eq 'QUOTA_DAILY').Count -ne 1 -or $stored -ne '3') {
        throw "Expected three reservations and one QUOTA_DAILY. Got $results, stored $stored."
    }
    Write-Output 'PASS: four concurrent preparations produced three reservations and one QUOTA_DAILY.'
}
finally {
    # Closing stdin rolls back any holder left open after an assertion failed.
    foreach ($session in $sessions) {
        if (-not $session.Process.HasExited) { $session.Process.StandardInput.Close() }
    }
    foreach ($session in $sessions) {
        if (-not $session.Process.WaitForExit(35000)) { $session.Process.Kill() }
    }
    $remaining = Invoke-RecitationSql @"
DELETE FROM auth.users WHERE id IN ('$teacher','$student','$uploader')
  AND raw_user_meta_data->>'test_run' = '$run';
SELECT count(*) FROM auth.users WHERE id IN ('$teacher','$student','$uploader');
"@
    foreach ($session in $sessions) { $session.Process.Dispose() }
    if ($remaining -ne '0') { throw 'Synthetic user cleanup failed.' }
}
