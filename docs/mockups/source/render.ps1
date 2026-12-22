# Renders mockups.html to PNGs in docs/mockups/ using headless Microsoft Edge.
# Usage:  powershell -File docs/mockups/source/render.ps1
$ErrorActionPreference = 'Continue'  # Edge logs "bytes written" to stderr
$edge = 'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
$src  = Join-Path $PSScriptRoot 'mockups.html'
$out  = Split-Path $PSScriptRoot -Parent
$url  = 'file:///' + ($src -replace '\\', '/')

# name, query, width, height
$jobs = @(
  @('layout-a-zen-canvas',   'sheet=A',       1600, 2360),
  @('layout-b-level-map',    'sheet=B',       1140, 1290),
  @('layout-c-chapters',     'sheet=C',       1610, 1290),
  @('layout-comparison',     'sheet=compare', 1610, 1290),
  @('screens/a1-playing',      'screen=A1', 390, 844),
  @('screens/a3-level-sheet',  'screen=A3', 390, 844),
  @('screens/a4-solved',       'screen=A4', 390, 844),
  @('screens/a5-desktop',      'screen=A5', 1440, 900),
  @('screens/b1-map',          'screen=B1', 390, 844),
  @('screens/b2-game',         'screen=B2', 390, 844),
  @('screens/c1-levels',       'screen=C1', 390, 844),
  @('screens/c2-play',         'screen=C2', 390, 844),
  @('screens/c3-stats',        'screen=C3', 390, 844)
)

New-Item -ItemType Directory -Force (Join-Path $out 'screens') | Out-Null
$profileDir = Join-Path $env:TEMP 'gradoku-mockup-edge'
foreach ($j in $jobs) {
  $png = Join-Path $out ($j[0] + '.png')
  & $edge --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=2 `
    "--user-data-dir=$profileDir" "--window-size=$($j[2]),$($j[3])" "--screenshot=$png" "$url`?$($j[1])" 2>&1 | Out-Null
  Write-Output "rendered $png"
}
