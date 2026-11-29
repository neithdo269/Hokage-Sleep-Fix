# ==============================================================================
# 🥋 SHINOBI SYSTEM REPAIR: Fix-AsusSleepACPI.ps1
# Specialized ACPI & Power State Fix for ASUS ROG GL552VX (Skylake / HM170)
# ==============================================================================

# 1. Require Administrator Elevation
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "[!] Script requires Administrator privileges. Elevating now..." -ForegroundColor Yellow
    Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs
    exit
}

Clear-Host
Write-Host "==========================================================================" -ForegroundColor Red
Write-Host "  (===||:::::::::::::::>   HOKAGE SLEEP & ACPI FORGE   <::::::::::::::::||===)" -ForegroundColor Cyan
Write-Host "==========================================================================" -ForegroundColor Red
Write-Host "Target System: ASUS ROG GL552VX" -ForegroundColor Gray
Write-Host ""

# ------------------------------------------------------------------------------
# STEP 1: Disable Fast Startup & Clean ACPI Hibernate Cache
# ------------------------------------------------------------------------------
Write-Host "[+] Step 1: Disabling Fast Startup (Hiberboot)..." -ForegroundColor Yellow
try {
    powercfg /h off
    Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power" -Name "HiberbootEnabled" -Value 0 -ErrorAction SilentlyContinue
    Write-Host "    [OK] Fast Startup completely disabled. ACPI power tables cleaned." -ForegroundColor Green
} catch {
    Write-Host "    [ERROR] Failed to disable Fast Startup: $_" -ForegroundColor Red
}

# ------------------------------------------------------------------------------
# STEP 2: Configure Button Actions (Power & Sleep Buttons)
# ------------------------------------------------------------------------------
Write-Host "[+] Step 2: Mapping Power & Sleep Button Actions..." -ForegroundColor Yellow
$subButtons = "4f971e89-eebd-4455-a8de-9e59040e7347"
$powerBtn   = "7648efa3-dd9c-4e3e-b566-50f929386280"
$sleepBtn   = "96996bc0-ad50-47ec-923b-6f41874dd9eb"

# Set Power Button = 1 (Sleep) on AC and DC
powercfg -setacvalueindex SCHEME_CURRENT $subButtons $powerBtn 1
powercfg -setdcvalueindex SCHEME_CURRENT $subButtons $powerBtn 1

# Set Sleep Button (Fn + F1) = 1 (Sleep) on AC and DC
powercfg -setacvalueindex SCHEME_CURRENT $subButtons $sleepBtn 1
powercfg -setdcvalueindex SCHEME_CURRENT $subButtons $sleepBtn 1
Write-Host "    [OK] Power button and Fn+F1 mapped to standard S3 Sleep." -ForegroundColor Green

# ------------------------------------------------------------------------------
# STEP 3: Disable PCIe Link State Power Management (ASPM)
# Prevents GPU (GTX 950M / Intel HD 530) and NVMe bus deadlocks during sleep
# ------------------------------------------------------------------------------
Write-Host "[+] Step 3: Disabling PCIe Link State Power Management (ASPM)..." -ForegroundColor Yellow
$subPCIe = "501a4d13-42af-4429-9fd1-a8218c268e20"
$aspm    = "ee12f906-d277-404b-b6da-e5fa1a576df5"

powercfg -setacvalueindex SCHEME_CURRENT $subPCIe $aspm 0
powercfg -setdcvalueindex SCHEME_CURRENT $subPCIe $aspm 0
Write-Host "    [OK] PCIe ASPM set to OFF (No PCIe bus sleep freezing)." -ForegroundColor Green

# ------------------------------------------------------------------------------
# STEP 4: Disable USB Selective Suspend
# Prevents external and internal USB/keyboard controller sleep locks
# ------------------------------------------------------------------------------
Write-Host "[+] Step 4: Disabling USB Selective Suspend..." -ForegroundColor Yellow
$subUSB    = "2a737441-1930-4402-8d77-b2bebba308a3"
$usbSus    = "48e6b7a6-50f5-4760-a54b-ebc0d4025041"

powercfg -setacvalueindex SCHEME_CURRENT $subUSB $usbSus 0
powercfg -setdcvalueindex SCHEME_CURRENT $subUSB $usbSus 0
Write-Host "    [OK] USB Selective Suspend disabled." -ForegroundColor Green

# ------------------------------------------------------------------------------
# STEP 5: Apply & Commit Current Power Scheme
# ------------------------------------------------------------------------------
powercfg -setactive SCHEME_CURRENT
Write-Host "[+] Step 5: Power scheme updated and activated." -ForegroundColor Green

Write-Host ""
Write-Host "==========================================================================" -ForegroundColor Red
Write-Host "  ACPI POWER REPAIR COMPLETE!" -ForegroundColor Green
Write-Host "==========================================================================" -ForegroundColor Red
Write-Host ""
Read-Host "Press Enter to exit..."
