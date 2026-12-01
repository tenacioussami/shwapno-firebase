param([string]$Config = 'firebase_config.emulator.json')
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot 'mobile')
flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'Flutter dependency installation failed.' }
flutter run -d chrome --web-port=8081 "--dart-define-from-file=$Config"
