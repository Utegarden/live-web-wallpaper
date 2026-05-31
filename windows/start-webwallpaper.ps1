# start-webwallpaper.ps1 — build WebWallpaper and register it as a startup program.
# Re-run any time you edit WebWallpaper.cs to apply changes.
#
# First-time setup: run this once in PowerShell as Administrator to allow local scripts:
#   Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned

$ErrorActionPreference = "Stop"
$dir = Split-Path -Parent $MyInvocation.MyCommand.Path
$binary = "$dir\bin\WebWallpaper.exe"

Write-Host "→ Building..."
dotnet build "$dir\WebWallpaper.csproj" -c Release -o "$dir\bin" --nologo

Write-Host "→ Registering startup entry..."
$regPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
Set-ItemProperty -Path $regPath -Name "WebWallpaper" -Value $binary

Write-Host "→ Stopping any running instance..."
Stop-Process -Name "WebWallpaper" -Force -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 500

Write-Host "→ Starting..."
Start-Process $binary

Write-Host ""
Write-Host "✓ WebWallpaper is running."
Write-Host "  To update: edit WebWallpaper.cs, then re-run .\start-webwallpaper.ps1"
Write-Host "  To remove: run .\stop-webwallpaper.ps1"
