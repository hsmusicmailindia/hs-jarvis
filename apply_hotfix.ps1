$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$studiosPath = Join-Path $projectRoot 'lib\screens\studios_screen.dart'
$sharedSource = Join-Path $projectRoot 'lib\screens\vocal_ai\vocal_ai_shared_widgets.dart'
$sharedTarget = Join-Path $projectRoot 'lib\screens\vocal_ai\vocal_ai_shared_widgets.dart'

if (-not (Test-Path $studiosPath)) {
  throw "studios_screen.dart not found at: $studiosPath"
}

$content = Get-Content $studiosPath -Raw
$content = $content.Replace('AICoachScreen()', 'AiCoachScreen()')
Set-Content -Path $studiosPath -Value $content -Encoding UTF8

Write-Host 'Hotfix applied successfully.' -ForegroundColor Green
Write-Host 'Now run: flutter clean; flutter pub get; flutter run' -ForegroundColor Cyan
