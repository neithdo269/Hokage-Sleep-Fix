@echo off
setlocal
cd /d "%~dp0"

call "C:\Program Files (x86)\Microsoft Visual Studio\18\BuildTools\VC\Auxiliary\Build\vcvars32.bat"
if errorlevel 1 exit /b 1

cl.exe /nologo /O2 /LD userenv_proxy.c /Fe:USERENV.dll user32.lib
if errorlevel 1 exit /b 1

del /q userenv_proxy.obj USERENV.exp USERENV.lib 2>nul
echo [OK] Da bien dich thanh cong: %~dp0USERENV.dll
