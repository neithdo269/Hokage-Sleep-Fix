@echo off
:: ==============================================================================
:: 🥋 HOKAGE HIBERNATE ACTIVATOR (Cứu cánh tối thượng cho ASUS ROG GL552)
:: Thay thế giấc ngủ S3 bị lỗi phần cứng bằng chế độ Ngủ Đông (Hibernate)
:: ==============================================================================

net session >nul 2>&1
if %errorLevel% neq 0 (
    echo [!] Requesting Administrator privileges...
    powershell.exe -NoProfile -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

echo ==========================================================================
echo   KICH HOAT CHE DO NGU DONG (HIBERNATE) CHO ASUS GL552
echo ==========================================================================
echo.

echo [+] 1. Bat tinh nang Hibernate trong Windows...
powercfg /h on

echo [+] 2. Hien thi tuy chon Hibernate trong Start Menu va Power Options...
reg add "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FlyoutMenuSettings" /v ShowHibernateOption /t REG_DWORD /d 1 /f >nul 2>&1

echo [+] 3. Gan nut Sleep (Fn + F1) sang che do HIBERNATE (Gia tri 2)...
:: Subgroup: SUB_BUTTONS (4f971e89-eebd-4455-a8de-9e59040e7347)
:: Setting: Sleep button action (96996bc0-ad50-47ec-923b-6f41874dd9eb) -> 2 (Hibernate)
powercfg -setacvalueindex SCHEME_CURRENT 4f971e89-eebd-4455-a8de-9e59040e7347 96996bc0-ad50-47ec-923b-6f41874dd9eb 2
powercfg -setdcvalueindex SCHEME_CURRENT 4f971e89-eebd-4455-a8de-9e59040e7347 96996bc0-ad50-47ec-923b-6f41874dd9eb 2
powercfg -setactive SCHEME_CURRENT

echo.
echo ==========================================================================
echo   HOAN TAT!
echo   - Che do Hibernate da duoc kich hoat.
echo   - Phim Fn + F1 da duoc chuyen sang NGU DONG (khong bao gio bi ket den nguon).
echo ==========================================================================
echo.
pause
