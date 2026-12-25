param(
  [switch]$Fast
)

$ErrorActionPreference = 'Stop'

Write-Host '==> 1/2 Running flutter analyze (strict)...' -ForegroundColor Cyan
flutter analyze --fatal-infos --fatal-warnings
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

if ($Fast) {
  Write-Host '==> 2/2 Running fast architecture guardrails only...' -ForegroundColor Cyan
  flutter test test/architecture/
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
  Write-Host 'Fast Flutter checks passed!' -ForegroundColor Green
  exit 0
}

Write-Host '==> 2/2 Running full test suite (includes test/architecture/)...' -ForegroundColor Cyan
flutter test
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host 'All Flutter quality gates passed!' -ForegroundColor Green
