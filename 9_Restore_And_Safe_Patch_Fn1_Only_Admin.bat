@echo off
:: Chay quyen Administrator de Khoi phuc va ap dung ban va Fn+F1 an toan tuyet doi
>nul 2>&1 "%SYSTEMROOT%\system32\cacls.exe" "%SYSTEMROOT%\system32\config\system"
if '%errorlevel%' NEQ '0' (
    echo Dang yeu cau quyen Administrator...
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)
cd /d "%~dp0"
powershell.exe -ExecutionPolicy Bypass -File "%~dp0SAFE_FIX_HCONTROL_FN1.ps1"
pause
