# Renders start_screen.html to PNGs in docs/mockups/start-screen/ using headless Microsoft Edge.
# Usage:  powershell -File docs/mockups/source/render_start_screen.ps1
$edge = 'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
$url = 'file:///' + ((Join-Path $PSScriptRoot 'start_screen.html') -replace '\\', '/')
$out = Join-Path (Split-Path $PSScriptRoot -Parent) 'start-screen'
$flutter = Split-Path (Split-Path (Get-Command flutter).Source)
$fonts = 'file:///' + ("$flutter\bin\cache\artifacts\material_fonts" -replace '\\', '/')
New-Item -ItemType Directory -Force $out | Out-Null
$views = @{ '1' = 'concept-1-one-page'; '2' = 'concept-2-poster'; '3' = 'concept-3-big-picture'; 'compare' = 'comparison' }
$running = foreach ($view in $views.Keys) {
  $edgeArgs = @('--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=2', '--virtual-time-budget=3000',
    "--user-data-dir=$env:TEMP\gradoku-edge-$view", '--window-size=1564,1290',
    "--screenshot=$out\$($views[$view]).png", "`"$url`?view=$view&fonts=$fonts`"")
  Start-Process $edge $edgeArgs -PassThru -WindowStyle Hidden
}
$running | Wait-Process -Timeout 60
Get-ChildItem $out -Filter *.png | Select-Object Name, Length
