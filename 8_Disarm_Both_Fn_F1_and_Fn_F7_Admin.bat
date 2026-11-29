@echo off
:: Chay voi quyen Administrator de Patch ca Fn+F1 va Fn+F7
>nul 2>&1 "%SYSTEMROOT%\system32\cacls.exe" "%SYSTEMROOT%\system32\config\system"
if '%errorlevel%' NEQ '0' (
    echo Dang yeu cau quyen Administrator...
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)
cd /d "%~dp0"
powershell.exe -ExecutionPolicy Bypass -File "%~dp0PATCH_ASUS_HOTKEYS_HOKAGE.ps1" -Mode Disarm-Both
pause
