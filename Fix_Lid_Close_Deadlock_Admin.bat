@echo off
>nul 2>&1 "%SYSTEMROOT%\system32\cacls.exe" "%SYSTEMROOT%\system32\config\system"
if '%errorlevel%' NEQ '0' (
    echo Dang yeu cau quyen Administrator...
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)
cd /d "%~dp0"

echo ==========================================================
echo   FIX TRIET DE LOI CLOSE THE LID (DONG NAP DEN MAN HINH)  
echo ==========================================================

echo [+] 1. Tat System Unattended Sleep Timeout (dang bi 120s -> 0)...
powercfg /setacvalueindex SCHEME_CURRENT 238c9fa8-0aad-41ed-83f4-97be242c8f20 7bc4a2f9-d8fc-4469-b07b-33eb785aaca0 0
powercfg /setdcvalueindex SCHEME_CURRENT 238c9fa8-0aad-41ed-83f4-97be242c8f20 7bc4a2f9-d8fc-4469-b07b-33eb785aaca0 0

echo [+] 2. Khoa Lid Close Action = Do nothing (AC & DC)...
powercfg /setacvalueindex SCHEME_CURRENT 4f971e89-eebd-4455-a8de-9e59040e7347 5ca83367-6e45-459f-a27b-476b1d01c936 0
powercfg /setdcvalueindex SCHEME_CURRENT 4f971e89-eebd-4455-a8de-9e59040e7347 5ca83367-6e45-459f-a27b-476b1d01c936 0

echo [+] 3. Tat Console Lock Display Off Timeout (dang bi 60s -> 0) & PCIe ASPM...
powercfg /setacvalueindex SCHEME_CURRENT 7516b95f-f776-4464-8c53-06167f40cc99 8ec4b3a5-6868-48c2-be75-4f3044be88a7 0
powercfg /setdcvalueindex SCHEME_CURRENT 7516b95f-f776-4464-8c53-06167f40cc99 8ec4b3a5-6868-48c2-be75-4f3044be88a7 0
powercfg /setacvalueindex SCHEME_CURRENT 501a4d13-42af-4429-9fd1-a8218c268e20 ee12f906-d277-404b-b6da-e5fa1a576df5 0
powercfg /setdcvalueindex SCHEME_CURRENT 501a4d13-42af-4429-9fd1-a8218c268e20 ee12f906-d277-404b-b6da-e5fa1a576df5 0

powercfg /setactive SCHEME_CURRENT

echo [+] 4. Vo hieu hoa cam bien ACPI Lid (ACPI\PNP0C0D) de khong ngat eDP khi dong nap...
powershell -Command "Get-PnpDevice | Where-Object { $_.InstanceId -like 'ACPI\PNP0C0D*' } | Disable-PnpDevice -Confirm:$false -ErrorAction SilentlyContinue"
pnputil /disable-device "ACPI\PNP0C0D\2&DABA3FF&0" >nul 2>&1

echo.
echo [*] Kiem tra trang thai ACPI Lid sau khi sua:
powershell -Command "Get-PnpDevice | Where-Object { $_.InstanceId -like 'ACPI\PNP0C0D*' } | Select-Object Status, FriendlyName, InstanceId | Format-Table -AutoSize"
echo [OK] Hoan tat! Truoc khi dong nap lau, chi can bam Fn+F7 (EcoLock) la tat man hinh an toan!
pause
