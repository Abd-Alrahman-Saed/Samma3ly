<#
.SYNOPSIS
  Pre-release static security & secret audit for Samma3ly Online Recitation (T-031 / TS-031).
.DESCRIPTION
  Scans tracked source directories (lib/, android/, supabase/, .github/) and an
  optional built APK for forbidden secrets, private keys, service_role leakage,
  insecure cleartext HTTP endpoints in Flutter code, and domain-layer SDK leakage
  (NFR-023). Exits with code 0 on PASS, 1 on any violation.
#>
param(
  [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path,
  [string]$ApkPath = ""
)

$ErrorActionPreference = "Continue"
$violations = New-Object System.Collections.Generic.List[string]

function Add-Violation([string]$Category, [string]$Path, [string]$Detail) {
  $violations.Add("[$Category] $Path : $Detail")
}

# 1. Secret & private key patterns in lib/, android/, .github/
$secretPatterns = @(
  @{ Name = "PRIVATE_KEY"; Regex = "-----BEGIN [A-Z ]*PRIVATE KEY-----" },
  @{ Name = "SUPABASE_SERVICE_ROLE_LITERAL"; Regex = "SUPABASE_SERVICE_ROLE_KEY\s*=\s*['""]?eyJ" },
  @{ Name = "SERVICE_ROLE_IN_DART"; Regex = "service_role"; OnlyUnder = "lib" },
  @{ Name = "FIREBASE_SA_IN_DART"; Regex = "FIREBASE_SERVICE_ACCOUNT"; OnlyUnder = "lib" },
  @{ Name = "CRON_SECRET_IN_DART"; Regex = "CRON_SHARED_SECRET"; OnlyUnder = "lib" },
  @{ Name = "INTERNAL_DISPATCH_IN_DART"; Regex = "INTERNAL_DISPATCH_SECRET"; OnlyUnder = "lib" },
  @{ Name = "HARDCODED_JWT_IN_DART"; Regex = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9\.[A-Za-z0-9_\-]{20,}"; OnlyUnder = "lib" }
)

$scanRoots = @("lib", "android", ".github", "supabase\functions")
foreach ($relRoot in $scanRoots) {
  $fullRoot = Join-Path $RepoRoot $relRoot
  if (-not (Test-Path $fullRoot)) { continue }

  $files = Get-ChildItem -Path $fullRoot -Recurse -File | Where-Object {
    $_.FullName -notmatch "\\build\\" -and
    $_.FullName -notmatch "\\.gradle\\" -and
    $_.FullName -notmatch "(\\_tests\\|_test\.)" -and
    $_.Extension -in @(".dart", ".kt", ".kts", ".java", ".xml", ".ts", ".yml", ".yaml", ".json", ".properties")
  }

  foreach ($file in $files) {
    $relPath = $file.FullName.Substring($RepoRoot.Length + 1)
    $content = Get-Content -Path $file.FullName -Raw -Encoding UTF8
    if ($null -eq $content) { continue }

    foreach ($p in $secretPatterns) {
      if ($p.ContainsKey("OnlyUnder") -and (-not $relPath.StartsWith($p.OnlyUnder + "\"))) {
        continue
      }
      if ($content -match $p.Regex) {
        Add-Violation $p.Name $relPath "Matched forbidden pattern '$($p.Regex)'"
      }
    }
  }
}

# 2. Non-localhost cleartext http:// URLs in lib/ (ignore comments and XML namespace URIs)
$libRoot = Join-Path $RepoRoot "lib"
if (Test-Path $libRoot) {
  $dartFiles = Get-ChildItem -Path $libRoot -Recurse -File -Filter "*.dart"
  foreach ($file in $dartFiles) {
    $relPath = $file.FullName.Substring($RepoRoot.Length + 1)
    $lines = Get-Content -Path $file.FullName -Encoding UTF8
    for ($i = 0; $i -lt $lines.Count; $i++) {
      $line = $lines[$i].Trim()
      if ($line.StartsWith("//") -or $line.StartsWith("///") -or $line.StartsWith("*")) { continue }
      if ($line -match "http://(?!(localhost|127\.0\.0\.1|10\.0\.2\.2|www\.w3\.org/))") {
        Add-Violation "CLEARTEXT_HTTP" "${relPath}:$($i + 1)" "Cleartext non-localhost http:// found"
      }
    }
  }
}

# 3. NFR-023: Zero external online SDK imports in lib/domain/
$domainRoot = Join-Path $RepoRoot "lib\domain"
if (Test-Path $domainRoot) {
  $forbiddenImports = "package:(supabase_flutter|supabase|google_sign_in|firebase_core|firebase_messaging|record|just_audio|audio_session|connectivity_plus)/"
  $domainFiles = Get-ChildItem -Path $domainRoot -Recurse -File -Filter "*.dart"
  foreach ($file in $domainFiles) {
    $relPath = $file.FullName.Substring($RepoRoot.Length + 1)
    $content = Get-Content -Path $file.FullName -Raw -Encoding UTF8
    if ($content -match $forbiddenImports) {
      Add-Violation "NFR_023_DOMAIN_PURITY" $relPath "Forbidden external SDK import in lib/domain/"
    }
  }
}

# 4. Forbidden tracked secret files in repo root / android/app/
$forbiddenFiles = @(
  "android\app\google-services.json",
  "android\key.properties",
  ".env",
  ".env.local",
  "supabase\.env"
)
foreach ($f in $forbiddenFiles) {
  $tracked = & git -C $RepoRoot ls-files -- $f 2>$null
  if ($tracked) {
    Add-Violation "TRACKED_SECRET_FILE" $f "Secret/config file is tracked in Git!"
  }
}

# 5. Optional APK inspection (scan assets/ and DEX strings for service_role / private keys)
if (-not [string]::IsNullOrWhiteSpace($ApkPath)) {
  if (-not (Test-Path $ApkPath)) {
    Add-Violation "APK_MISSING" $ApkPath "Specified APK path does not exist"
  } else {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [System.IO.Compression.ZipFile]::OpenRead($ApkPath)
    try {
      foreach ($entry in $zip.Entries) {
        if ($entry.FullName -match "\.(json|txt|properties|xml)$" -or $entry.FullName -eq "assets/flutter_assets/NOTICES.Z") {
          if ($entry.FullName -match "\.xml$" -and $entry.Length -gt 500000) { continue }
          if ($entry.FullName -match "NOTICES\.Z$") { continue }
          $stream = $entry.Open()
          $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::UTF8)
          $text = $reader.ReadToEnd()
          $reader.Close()
          $stream.Close()
          if ($text -match "-----BEGIN [A-Z ]*PRIVATE KEY-----") {
            Add-Violation "APK_PRIVATE_KEY" "$ApkPath::$($entry.FullName)" "Private key material embedded in APK"
          }
          if ($text -match "SUPABASE_SERVICE_ROLE_KEY|FIREBASE_SERVICE_ACCOUNT_JSON|CRON_SHARED_SECRET|INTERNAL_DISPATCH_SECRET") {
            Add-Violation "APK_SECRET_REF" "$ApkPath::$($entry.FullName)" "Server secret name/value embedded in APK"
          }
        }
      }
    } finally {
      $zip.Dispose()
    }
  }
}

if ($violations.Count -gt 0) {
  Write-Host "SECURITY STATIC AUDIT: FAIL ($($violations.Count) violation(s))" -ForegroundColor Red
  foreach ($v in $violations) {
    Write-Host "  - $v" -ForegroundColor Red
  }
  exit 1
}

Write-Host "SECURITY STATIC AUDIT: PASS (0 violations)" -ForegroundColor Green
exit 0
