@echo off
>nul 2>&1 "%SYSTEMROOT%\system32\cacls.exe" "%SYSTEMROOT%\system32\config\system"
if '%errorlevel%' NEQ '0' (
    echo Dang yeu cau quyen Administrator...
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

echo [*] Dang bat lai cam bien ACPI Lid (ACPI\PNP0C0D)...
pnputil /enable-device "ACPI\PNP0C0D\2&DABA3FF&0" >nul 2>&1
powershell -Command "Get-PnpDevice | Where-Object { $_.InstanceId -like 'ACPI\PNP0C0D*' } | Enable-PnpDevice -Confirm:$false -ErrorAction SilentlyContinue"
powershell -Command "Get-PnpDevice | Where-Object { $_.InstanceId -like 'ACPI\PNP0C0D*' } | Select-Object Status, FriendlyName, InstanceId | Format-Table -AutoSize"
pause
