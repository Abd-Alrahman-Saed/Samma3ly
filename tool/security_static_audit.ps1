<#
.SYNOPSIS
  Pre-release static security & secret audit for Samma3ly Online Recitation (T-031 / TS-031).
.DESCRIPTION
  Scans tracked source directories (lib/, android/, supabase/, .github/) and an
  optional built APK (including classes*.dex, lib/*/libapp.so, kernel_blob.bin,
  and embedded text configs) for forbidden secrets, private keys, service_role
  leakage, hardcoded JWTs, insecure cleartext HTTP endpoints in Flutter code,
  and domain-layer SDK leakage (NFR-023). Exits with code 0 on PASS, 1 on any violation.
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

function Normalize-RelPath([string]$FullPath) {
  return $FullPath.Substring($RepoRoot.Length + 1).Replace('\', '/')
}

# 1. Secret & private key patterns in lib/, android/, .github/, supabase/functions/
$secretPatterns = @(
  @{ Name = "PRIVATE_KEY"; Regex = "-----BEGIN [A-Z ]*PRIVATE KEY-----" },
  @{ Name = "SUPABASE_SERVICE_ROLE_LITERAL"; Regex = "SUPABASE_SERVICE_ROLE_KEY\s*=\s*['""]?eyJ" },
  @{ Name = "SERVICE_ROLE_IN_CLIENT"; Regex = "service_role"; OnlyUnder = @("lib/", "android/") },
  @{ Name = "FIREBASE_SA_IN_CLIENT"; Regex = "FIREBASE_SERVICE_ACCOUNT"; OnlyUnder = @("lib/", "android/") },
  @{ Name = "CRON_SECRET_IN_CLIENT"; Regex = "CRON_SHARED_SECRET"; OnlyUnder = @("lib/", "android/") },
  @{ Name = "INTERNAL_DISPATCH_IN_CLIENT"; Regex = "INTERNAL_DISPATCH_SECRET"; OnlyUnder = @("lib/", "android/") },
  @{ Name = "HARDCODED_JWT_IN_CLIENT"; Regex = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9\.[A-Za-z0-9_\-]{20,}"; OnlyUnder = @("lib/", "android/") }
)

$scanRoots = @("lib", "android", ".github", (Join-Path "supabase" "functions"))
foreach ($relRoot in $scanRoots) {
  $fullRoot = Join-Path $RepoRoot $relRoot
  if (-not (Test-Path $fullRoot)) { continue }

  $files = Get-ChildItem -Path $fullRoot -Recurse -File | Where-Object {
    $norm = $_.FullName.Replace('\', '/')
    $norm -notmatch "/build/" -and
    $norm -notmatch "/\.gradle/" -and
    $norm -notmatch "(/_tests/|_test\.)" -and
    $_.Extension -in @(".dart", ".kt", ".kts", ".java", ".xml", ".ts", ".yml", ".yaml", ".json", ".properties")
  }

  foreach ($file in $files) {
    $relPath = Normalize-RelPath $file.FullName
    $content = Get-Content -Path $file.FullName -Raw -Encoding UTF8
    if ($null -eq $content) { continue }

    foreach ($p in $secretPatterns) {
      if ($p.ContainsKey("OnlyUnder")) {
        $matchedPrefix = $false
        foreach ($prefix in $p.OnlyUnder) {
          if ($relPath.StartsWith($prefix)) { $matchedPrefix = $true; break }
        }
        if (-not $matchedPrefix) { continue }
      }
      if ($content -match $p.Regex) {
        Add-Violation $p.Name $relPath "Matched forbidden pattern '$($p.Regex)'"
      }
    }
  }
}

# 2. Non-localhost cleartext http:// URLs in lib/ (ignore comments and W3C SVG XML namespace)
$libRoot = Join-Path $RepoRoot "lib"
if (Test-Path $libRoot) {
  $dartFiles = Get-ChildItem -Path $libRoot -Recurse -File -Filter "*.dart"
  foreach ($file in $dartFiles) {
    $relPath = Normalize-RelPath $file.FullName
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
$domainRoot = Join-Path $RepoRoot (Join-Path "lib" "domain")
if (Test-Path $domainRoot) {
  $forbiddenImports = "package:(supabase_flutter|supabase|google_sign_in|firebase_core|firebase_messaging|record|just_audio|audio_session|connectivity_plus)/"
  $domainFiles = Get-ChildItem -Path $domainRoot -Recurse -File -Filter "*.dart"
  foreach ($file in $domainFiles) {
    $relPath = Normalize-RelPath $file.FullName
    $content = Get-Content -Path $file.FullName -Raw -Encoding UTF8
    if ($content -match $forbiddenImports) {
      Add-Violation "NFR_023_DOMAIN_PURITY" $relPath "Forbidden external SDK import in lib/domain/"
    }
  }
}

# 4. Forbidden tracked secret / signing files in Git (T-031 / T-034)
$forbiddenTrackedPatterns = @(
  "android/app/google-services.json",
  "android/key.properties",
  ".env",
  ".env.local",
  ".env.prod",
  "supabase/.env",
  "*.jks",
  "*.keystore"
)
foreach ($pattern in $forbiddenTrackedPatterns) {
  $tracked = & git -C $RepoRoot ls-files -- $pattern 2>$null
  if ($tracked) {
    foreach ($hit in $tracked) {
      Add-Violation "TRACKED_SECRET_FILE" $hit "Secret/signing file is tracked in Git!"
    }
  }
}

# 5. Optional APK inspection (scans classes*.dex, lib/*/libapp.so, kernel_blob.bin, and text configs)
if (-not [string]::IsNullOrWhiteSpace($ApkPath)) {
  if (-not (Test-Path $ApkPath)) {
    Add-Violation "APK_MISSING" $ApkPath "Specified APK path does not exist"
  } else {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $latin1 = [System.Text.Encoding]::GetEncoding(28591)
    $apkPatterns = @(
      @{ Name = "APK_PRIVATE_KEY"; Regex = "-----BEGIN [A-Z ]*PRIVATE KEY-----(?:\r?\n|\\n)[A-Za-z0-9+/=\s]{32,}" },
      @{ Name = "APK_SERVER_SECRET_REF"; Regex = "SUPABASE_SERVICE_ROLE_KEY|FIREBASE_SERVICE_ACCOUNT_JSON|CRON_SHARED_SECRET|INTERNAL_DISPATCH_SECRET" },
      @{ Name = "APK_SUPABASE_SECRET_KEY"; Regex = "sb_secret_[A-Za-z0-9_\-]{16,}" },
      @{ Name = "APK_SERVICE_ROLE_JWT_CLAIM"; Regex = "InJvbGUiOiJzZXJ2aWNlX3JvbGUi" },
      @{ Name = "APK_HARDCODED_JWT"; Regex = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9\.[A-Za-z0-9_\-]{20,}" }
    )
    $zip = [System.IO.Compression.ZipFile]::OpenRead($ApkPath)
    try {
      foreach ($entry in $zip.Entries) {
        $name = $entry.FullName
        $isBinaryCode = ($name -match "^classes\d*\.dex$") -or
                        ($name -match "^lib/.+/libapp\.so$") -or
                        ($name -eq "assets/flutter_assets/kernel_blob.bin")
        $isTextConfig = ($name -match "\.(json|txt|properties|xml)$") -and ($entry.Length -le 500000)

        if (-not ($isBinaryCode -or $isTextConfig)) { continue }

        $stream = $entry.Open()
        $ms = New-Object System.IO.MemoryStream
        try {
          $stream.CopyTo($ms)
          $text = $latin1.GetString($ms.ToArray())
          foreach ($p in $apkPatterns) {
            if ($text -match $p.Regex) {
              Add-Violation $p.Name "${ApkPath}::$name" "Matched forbidden pattern '$($p.Regex)'"
            }
          }
        } finally {
          $ms.Dispose()
          $stream.Close()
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
