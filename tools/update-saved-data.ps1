# Refreshes data/saved.js: the offline copy used when the live API is unreachable.
# Run it on the morning of the exhibition (needs internet):
#   powershell -ExecutionPolicy Bypass -File tools\update-saved-data.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$url  = 'https://air-quality-api.open-meteo.com/v1/air-quality?latitude=32.08&longitude=34.78&hourly=pm2_5,nitrogen_dioxide&past_days=4&forecast_days=1&timezone=Asia%2FJerusalem'
$j    = Invoke-RestMethod -Uri $url -TimeoutSec 20

$tz   = [TimeZoneInfo]::FindSystemTimeZoneById('Israel Standard Time')
$now  = [TimeZoneInfo]::ConvertTimeFromUtc([DateTime]::UtcNow, $tz)
$key  = $now.ToString('yyyy-MM-ddTHH:00')
$end  = [Array]::IndexOf($j.hourly.time, $key) + 1
if ($end -lt 73) { throw "Current hour $key not found in API response" }
$s    = $end - 72

$times = $j.hourly.time[$s..($end-1)]
$pm    = $j.hourly.pm2_5[$s..($end-1)]           | ForEach-Object { if ($null -eq $_) { 'null' } else { $_ } }
$no2   = $j.hourly.nitrogen_dioxide[$s..($end-1)] | ForEach-Object { if ($null -eq $_) { 'null' } else { $_ } }

$js = @"
// Offline copy of Tel Aviv air (CAMS model via Open-Meteo, 32.08N 34.78E).
// Written by tools/update-saved-data.ps1 on $($now.ToString('yyyy-MM-dd HH:mm')) Israel time. Shown on screen as SAVED, never as LIVE.
window.SAVED_AIR = {
  fetched: "$($now.ToString('yyyy-MM-ddTHH:mm'))",
  source: "CAMS model via Open-Meteo",
  times: ["$($times -join '","')"],
  pm25: [$($pm -join ',')],
  no2: [$($no2 -join ',')]
};
"@
Set-Content -Path (Join-Path $root 'data\saved.js') -Value $js -Encoding utf8
Write-Output "Saved 72 hours ending $($times[-1]) to data\saved.js"
