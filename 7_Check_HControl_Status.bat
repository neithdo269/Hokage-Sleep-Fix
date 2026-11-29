@echo off
cd /d "%~dp0"
powershell.exe -ExecutionPolicy Bypass -File "%~dp0PATCH_ASUS_HOTKEYS_HOKAGE.ps1" -Mode Status
pause
