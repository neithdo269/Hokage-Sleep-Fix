@echo off
:: Chay quyen Administrator de Thuc thi Vi phau nhị phan cho ca Fn+F1 va Fn+F7
>nul 2>&1 "%SYSTEMROOT%\system32\cacls.exe" "%SYSTEMROOT%\system32\config\system"
if '%errorlevel%' NEQ '0' (
    echo Dang yeu cau quyen Administrator...
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)
cd /d "%~dp0"
powershell.exe -ExecutionPolicy Bypass -File "%~dp0SURGICAL_PATCH_BOTH_FN1_AND_FN7.ps1"
pause
