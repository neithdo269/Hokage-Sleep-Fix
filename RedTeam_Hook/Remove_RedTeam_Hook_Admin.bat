@echo off
>nul 2>&1 "%SYSTEMROOT%\system32\cacls.exe" "%SYSTEMROOT%\system32\config\system"
if '%errorlevel%' NEQ '0' (
    echo Dang yeu cau quyen Administrator...
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)
cd /d "%~dp0"

set "TARGET_DIR=C:\Program Files (x86)\ASUS\ATK Package\ATK Hotkey"

echo [*] Tam dung ASLDRService va HControl.exe...
net stop ASLDRService >nul 2>&1
taskkill /F /IM HControl.exe >nul 2>&1
timeout /t 1 /nobreak >nul

del /F /Q "%TARGET_DIR%\USERENV.dll" 2>nul
del /F /Q "%TARGET_DIR%\HControlHook.ini" 2>nul

echo [*] Khoi dong lai ASLDRService...
net start ASLDRService >nul 2>&1
timeout /t 2 /nobreak >nul

echo [OK] Da go bo Red Team DLL Proxy sach se!
pause
