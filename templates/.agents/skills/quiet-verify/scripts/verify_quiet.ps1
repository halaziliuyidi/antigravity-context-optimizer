<#
.SYNOPSIS
  quiet-verify: Cross-language low-noise build & test wrapper for Google Antigravity on Windows.
  Suppresses compiler progress bars and truncates error floods to <= 25 high-signal lines.
#>
param(
  [ValidateSet("check", "test", "all")]
  [string]$Mode = "all",
  [string]$Filter = "",
  [string]$WorkDir = ".",
  [int]$MaxErrors = 25,
  [switch]$Help
)

if ($Help) {
  Write-Output "Usage: verify_quiet.ps1 [-Mode check|test|all] [-Filter <pattern>] [-WorkDir <dir>] [-MaxErrors <N>]"
  Write-Output "Env Overrides: `$env:QUIET_VERIFY_CHECK_CMD, `$env:QUIET_VERIFY_TEST_CMD"
  exit 0
}

Set-Location -Path $WorkDir -ErrorAction Stop

function Get-NodePackageManager {
  if (Test-Path "pnpm-lock.yaml") { return "pnpm" }
  if ((Test-Path "bun.lockb") -or (Test-Path "bun.lock")) { return "bun" }
  if (Test-Path "yarn.lock") { return "yarn" }
  return "npm"
}

function Invoke-QuietStage {
  param(
    [string]$StageLabel,
    [string]$CommandText
  )

  $env:CARGO_TERM_COLOR = "never"
  $env:NO_COLOR = "1"

  $output = & cmd.exe /d /s /c "$CommandText 2>&1"
  $exitCode = $LASTEXITCODE

  if ($exitCode -eq 0) {
    Write-Output "[PASS] $StageLabel verified"
    return $true
  }

  $lines = @()
  foreach ($line in $output) {
    $clean = ($line -replace '\x1B\[[0-9;]*[a-zA-Z]', '').TrimEnd()
    if (-not [string]::IsNullOrWhiteSpace($clean)) {
      $lines += $clean
    }
  }

  $highlights = @($lines | Where-Object { $_ -match '(?i)(error(\[|:|\s)|failed|panic|exception|assert|:\d+:\d+:)' })
  if ($highlights.Count -eq 0) {
    $highlights = $lines
  }

  Write-Output "[FAIL] $StageLabel failed (exit $exitCode)"
  $highlights | Select-Object -First $MaxErrors | ForEach-Object { Write-Output $_ }

  if ($highlights.Count -gt $MaxErrors) {
    Write-Output "... [TRUNCATED: showing first $MaxErrors of $($highlights.Count) diagnostic lines. Fix top errors first.]"
  }
  return $false
}

function Invoke-CheckStage {
  if (-not [string]::IsNullOrWhiteSpace($env:QUIET_VERIFY_CHECK_CMD)) {
    return (Invoke-QuietStage -StageLabel "custom:check" -CommandText $env:QUIET_VERIFY_CHECK_CMD)
  }

  $ranAny = $false
  if (Test-Path "Cargo.toml") {
    $ranAny = $true
    $cmd = "cargo check --workspace --all-targets --quiet --message-format=short"
    if ($Filter) { $cmd = "cargo check -p $Filter --all-targets --quiet --message-format=short" }
    if (-not (Invoke-QuietStage -StageLabel "rust:cargo-check" -CommandText $cmd)) { return $false }
  }

  if (Test-Path "package.json") {
    $ranAny = $true
    $pm = Get-NodePackageManager
    $pkgRaw = Get-Content "package.json" -Raw
    if ($pkgRaw -match '"typecheck"\s*:') {
      if (-not (Invoke-QuietStage -StageLabel "node:$pm-typecheck" -CommandText "$pm run --silent typecheck")) { return $false }
    } elseif (Test-Path "tsconfig.json") {
      if (-not (Invoke-QuietStage -StageLabel "node:tsc" -CommandText "npx tsc --noEmit --pretty false")) { return $false }
    } elseif ($pkgRaw -match '"build"\s*:') {
      if (-not (Invoke-QuietStage -StageLabel "node:$pm-build" -CommandText "$pm run --silent build")) { return $false }
    }
  }

  if (Test-Path "go.mod") {
    $ranAny = $true
    $target = if ($Filter) { $Filter } else { "./..." }
    if (-not (Invoke-QuietStage -StageLabel "go:vet" -CommandText "go vet $target")) { return $false }
  }

  if ((Get-ChildItem -Filter "*.sln" -ErrorAction SilentlyContinue) -or (Get-ChildItem -Filter "*.csproj" -ErrorAction SilentlyContinue)) {
    $ranAny = $true
    if (-not (Invoke-QuietStage -StageLabel "dotnet:build" -CommandText "dotnet build --nologo -v q /clp:ErrorsOnly")) { return $false }
  }

  if ((Test-Path "pyproject.toml") -or (Test-Path "pytest.ini")) {
    $ranAny = $true
    if (Get-Command ruff -ErrorAction SilentlyContinue) {
      if (-not (Invoke-QuietStage -StageLabel "python:ruff" -CommandText "ruff check --output-format=concise .")) { return $false }
    } else {
      if (-not (Invoke-QuietStage -StageLabel "python:compileall" -CommandText "python -m compileall -q .")) { return $false }
    }
  }

  if (-not $ranAny) {
    Write-Output "[WARN] No supported manifest found in $(Get-Location). Set `$env:QUIET_VERIFY_CHECK_CMD."
    exit 2
  }
  return $true
}

function Invoke-TestStage {
  if (-not [string]::IsNullOrWhiteSpace($env:QUIET_VERIFY_TEST_CMD)) {
    return (Invoke-QuietStage -StageLabel "custom:test" -CommandText $env:QUIET_VERIFY_TEST_CMD)
  }

  $ranAny = $false
  if (Test-Path "Cargo.toml") {
    $ranAny = $true
    $cmd = "cargo test --workspace --quiet --message-format=short"
    if ($Filter) { $cmd = "$cmd $Filter" }
    if (-not (Invoke-QuietStage -StageLabel "rust:cargo-test" -CommandText $cmd)) { return $false }
  }

  if (Test-Path "package.json") {
    $pkgRaw = Get-Content "package.json" -Raw
    if ($pkgRaw -match '"test"\s*:') {
      $ranAny = $true
      $pm = Get-NodePackageManager
      $cmd = "$pm test --silent"
      if ($Filter) { $cmd = "$cmd -- $Filter" }
      if (-not (Invoke-QuietStage -StageLabel "node:$pm-test" -CommandText $cmd)) { return $false }
    }
  }

  if (Test-Path "go.mod") {
    $ranAny = $true
    $cmd = if ($Filter) { "go test ./... -run $Filter" } else { "go test ./..." }
    if (-not (Invoke-QuietStage -StageLabel "go:test" -CommandText $cmd)) { return $false }
  }

  if ((Test-Path "pyproject.toml") -or (Test-Path "pytest.ini")) {
    $ranAny = $true
    $cmd = if ($Filter) { "pytest -q --tb=short --no-header -k $Filter" } else { "pytest -q --tb=short --no-header" }
    if (-not (Invoke-QuietStage -StageLabel "python:pytest" -CommandText $cmd)) { return $false }
  }

  if (-not $ranAny) {
    Write-Output "[WARN] No test manifest found in $(Get-Location). Set `$env:QUIET_VERIFY_TEST_CMD."
    exit 2
  }
  return $true
}

$ok = $true
switch ($Mode) {
  "check" { $ok = Invoke-CheckStage }
  "test"  { $ok = Invoke-TestStage }
  "all"   { $ok = (Invoke-CheckStage) -and (Invoke-TestStage) }
}

if (-not $ok) { exit 1 }
exit 0
