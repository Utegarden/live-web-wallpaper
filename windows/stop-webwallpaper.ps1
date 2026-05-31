# stop-webwallpaper.ps1 — stop WebWallpaper and remove it from startup.

Write-Host "→ Stopping WebWallpaper..."
Stop-Process -Name "WebWallpaper" -Force -ErrorAction SilentlyContinue

Write-Host "→ Removing startup entry..."
$regPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
Remove-ItemProperty -Path $regPath -Name "WebWallpaper" -ErrorAction SilentlyContinue

Write-Host ""
Write-Host "✓ WebWallpaper stopped and removed from startup."
Write-Host "  Source files remain. Run .\start-webwallpaper.ps1 to reinstall."
