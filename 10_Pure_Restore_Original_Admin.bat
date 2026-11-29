@echo off
:: Khoi phuc 100% file goc HControl.exe ban dau khong sua doi bat ky byte nao
>nul 2>&1 "%SYSTEMROOT%\system32\cacls.exe" "%SYSTEMROOT%\system32\config\system"
if '%errorlevel%' NEQ '0' (
    echo Dang yeu cau quyen Administrator...
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)
cd /d "%~dp0"
powershell.exe -ExecutionPolicy Bypass -Command "& { Stop-Service -Name ASLDRService -Force -ErrorAction SilentlyContinue; Get-Process -Name HControl -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue; Copy-Item -Path 'C:\Program Files (x86)\ASUS\ATK Package\ATK Hotkey\HControl.exe.orig' -Destination 'C:\Program Files (x86)\ASUS\ATK Package\ATK Hotkey\HControl.exe' -Force; Start-Service -Name ASLDRService -ErrorAction SilentlyContinue; Write-Host '>>> DA KHOI PHUC NGUYEN BAN FILE GOC 100% <<<' -ForegroundColor Green }"
pause
