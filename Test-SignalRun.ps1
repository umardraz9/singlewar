param([ValidateSet("all","shop","survival","helicopter","titan","battle")][string]$Suite="all",[string]$Godot=$env:GODOT_BIN)
$ErrorActionPreference="Stop"
if (!$Godot) { $Godot=(Get-Command godot.exe -ErrorAction SilentlyContinue).Source }
if (!$Godot) { $Godot="$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64.exe\Godot.exe.exe" }
if (!(Test-Path -LiteralPath $Godot)) { throw "Specify the Godot 4 executable with -Godot" }
$dir=Join-Path $PSScriptRoot "build\local-tests"
$log=Join-Path $dir (Get-Date -Format "yyyyMMdd-HHmmss-fff")
$old=$env:APPDATA
try {
    $env:APPDATA=Join-Path $dir "profile"
    New-Item -ItemType Directory $env:APPDATA -Force | Out-Null
    & $Godot --headless --path $PSScriptRoot --script res://build/local-tests/harbor.gd -- --test-save $Suite.ToLowerInvariant() 2>&1 | Tee-Object -FilePath "$log.log"
    $status=$LASTEXITCODE
} finally { $env:APPDATA=$old }
$lines=Get-Content "$log.log"
$result=$lines | Where-Object { $_ -like "LOCAL_RESULT *" } | Select-Object -Last 1
if (!$result) { throw "Missing results. See $log.log" }
$data=$result.Substring(13) | ConvertFrom-Json
if ($status -ne 0 -or ($lines -match "SCRIPT ERROR|ERROR:")) { $data.pass=$false }
$data | ConvertTo-Json -Depth 10 | Set-Content "$log.json" -Encoding UTF8
Write-Host "Report $log.json"
if (!$data.pass) { throw "Level 4 test failed. See $log.log" }
