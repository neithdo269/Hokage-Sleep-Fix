# ==============================================================================
# 🥋 SHINOBI CLEAN S3 SLEEP: Hokage-SafeSleep.ps1
# Bypasses OEM hotkey bugs and safely invokes Windows native S3 Suspend
# ==============================================================================

Write-Host "Initiating Clean S3 Standby..." -ForegroundColor Cyan
Add-Type -Assembly System.Windows.Forms
[System.Windows.Forms.Application]::SetSuspendState([System.Windows.Forms.PowerState]::Suspend, $false, $false)
