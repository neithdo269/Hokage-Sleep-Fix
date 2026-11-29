# ==============================================================================
# 🥋 SHINOBI SYSTEM HEALTH & STABILITY TEST: Hokage-5x-TestRun.ps1
# Automates a 5-Cycle Windows 10 Stability & Display/Power Validation Suite
# ==============================================================================

$report = @()

Write-Host "==========================================================================" -ForegroundColor Red
Write-Host "  (===||:::::::::::::::>  HOKAGE 5-CYCLE STABILITY TEST  <::::::::::::::::||===)" -ForegroundColor Cyan
Write-Host "==========================================================================" -ForegroundColor Red
Write-Host "Target: Windows 10 (ASUS ROG GL552VX)" -ForegroundColor Gray
Write-Host "Testing Display Subsystem, Intel MEI, Power Timeouts, and Input Controllers..." -ForegroundColor Gray
Write-Host ""

for ($i = 1; $i -le 5; $i++) {
    Write-Host "[*] Executing Cycle $i of 5..." -ForegroundColor Yellow
    $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
    
    # 1. Check Intel Management Engine Interface
    $mei = Get-PnpDevice -FriendlyName "*Intel*Management*Engine*" -ErrorAction SilentlyContinue | Select-Object -First 1
    $meiStatus = if ($mei.Status -eq "OK" -and $mei.Problem -eq "CM_PROB_NONE") { "PASS (OK)" } else { "FAIL ($($mei.Status))" }

    # 2. Check Display Adapters (Intel HD 530 & NVIDIA GTX 950M)
    $gpus = Get-CimInstance Win32_VideoController
    $intelGpu = $gpus | Where-Object { $_.Name -like "*Intel*" }
    $nvidiaGpu = $gpus | Where-Object { $_.Name -like "*NVIDIA*" }
    $gpuStatus = if ($intelGpu -and $nvidiaGpu) { "PASS (2/2 Active)" } else { "WARN (1/2 Active)" }

    # 3. Check Keyboard & ATK Controller (ACPI\ATK3001 & HControl)
    $kb = Get-PnpDevice | Where-Object { $_.InstanceId -like "*ATK3001*" } | Select-Object -First 1
    $hcontrol = Get-Process -Name "HControl" -ErrorAction SilentlyContinue
    $kbStatus = if ($kb.Status -eq "OK" -and $hcontrol) { "PASS (Connected & Hooked)" } else { "WARN" }

    # 4. Check Powercfg Timeouts (Display & Standby must be 0 / Never)
    $scheme = (powercfg /getactivescheme).Split()[3]
    $vidAC = (powercfg /q $scheme 7516b95f-f776-4464-8c53-06167f40cc99 3c0bc021-c8a8-4e07-a973-6b14cbcb2b7e | Select-String "Current AC Power Setting Index").Line.Split()[-1]
    $standbyAC = (powercfg /q $scheme 238c9fa8-0aad-41ed-83f4-97be242c8f20 29f6c1db-86da-48c5-9fdb-f2b67b1f44da | Select-String "Current AC Power Setting Index").Line.Split()[-1]
    $timeoutStatus = if ($vidAC -eq "0x00000000" -and $standbyAC -eq "0x00000000") { "PASS (Locked to Never)" } else { "FAIL (Auto-timeout active)" }

    # 5. Check Kernel-Power & Display Crash Events in past 5 minutes
    $recentCrashes = Get-WinEvent -FilterHashtable @{LogName='System'; Level=2; StartTime=(Get-Date).AddMinutes(-5)} -ErrorAction SilentlyContinue | Where-Object { $_.ProviderName -like "*Kernel-Power*" -or $_.ProviderName -like "*Display*" }
    $eventStatus = if (-not $recentCrashes) { "PASS (0 Critical Errors)" } else { "WARN ($($recentCrashes.Count) Errors)" }

    # 6. Win32 Display Panel Query & Heartbeat Check
    $signature = @"
    [DllImport("user32.dll")]
    public static extern IntPtr GetDC(IntPtr hWnd);
    [DllImport("user32.dll")]
    public static extern int ReleaseDC(IntPtr hWnd, IntPtr hDC);
"@
    $user32 = Add-Type -MemberDefinition $signature -Name "DisplayProbe_$i" -Namespace "HokageTest_$i" -PassThru
    $hdc = $user32::GetDC([IntPtr]::Zero)
    $displayProbe = if ($hdc -ne [IntPtr]::Zero) { 
        $user32::ReleaseDC([IntPtr]::Zero, $hdc) | Out-Null
        "PASS (Display Pipeline Ready)" 
    } else { 
        "FAIL (Display DC Lost)" 
    }

    $stopwatch.Stop()
    $latencyMs = $stopwatch.ElapsedMilliseconds

    $resultRow = [PSCustomObject]@{
        Cycle           = "Cycle #$i"
        Intel_MEI       = $meiStatus
        Display_Adapter = $gpuStatus
        Display_Probe   = $displayProbe
        Keyboard_ATK    = $kbStatus
        Timeouts_Never  = $timeoutStatus
        Error_Events    = $eventStatus
        Response_Time   = "${latencyMs}ms"
    }

    $report += $resultRow
    Write-Host "    -> Result: Intel ME: $meiStatus | Probe: $displayProbe | Latency: ${latencyMs}ms" -ForegroundColor Green
    Start-Sleep -Milliseconds 600
}

Write-Host ""
Write-Host "==========================================================================" -ForegroundColor Red
Write-Host "  5-CYCLE TEST RUN COMPLETE" -ForegroundColor Green
Write-Host "==========================================================================" -ForegroundColor Red
$report | Format-Table -AutoSize
