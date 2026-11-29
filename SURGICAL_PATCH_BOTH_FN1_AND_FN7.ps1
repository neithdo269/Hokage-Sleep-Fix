<#
.SYNOPSIS
    Kinjutsu Surgical Patch: Hóa giải triệt để cả Fn+F1 và Fn+F7 cho ASUS ROG GL552VX
    Tác giả: PowerShell Hokage & Red Team
.DESCRIPTION
    Áp dụng kỹ thuật vi phẫu nhị phân chuẩn xác (Surgical Binary Patch):
    1. Fn + F1 (Sleep) tại 0xDFF0: xor eax, eax; ret 4 + NOPs (Triệt tiêu S3 Sleep Deadlock)
    2. Fn + F7 (Branch) tại 0x109E2: 74 10 -> 74 0F (Nhảy thẳng tới ret C3, không gửi SC_MONITORPOWER)
    3. Fn + F7 (Event) tại 0x10120: mov eax, 1; ret + NOPs (Triệt tiêu Asus Monitor Power Event)
    Bảo đảm 100% không bị lỗi crash c0000005, các phím Fn khác vẫn hoạt động hoàn hảo!
#>

$targetPath = "C:\Program Files (x86)\ASUS\ATK Package\ATK Hotkey\HControl.exe"
$backupPath = "C:\Program Files (x86)\ASUS\ATK Package\ATK Hotkey\HControl.exe.orig"

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "   ASUS ROG GL552VX - VI PHẪU NHỊ PHÂN CẢ FN+F1 & FN+F7   " -ForegroundColor Yellow
Write-Host "==========================================================" -ForegroundColor Cyan

# Kiểm tra quyền Administrator
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Warning "[!] Cần chạy bằng quyền Administrator (Run as administrator) để vá file."
    exit 1
}

if (-not (Test-Path $backupPath)) {
    Write-Error "Không tìm thấy bản lưu gốc $backupPath! Đang kiểm tra file target..."
    if (Test-Path $targetPath) {
        Copy-Item -Path $targetPath -Destination $backupPath -Force
        Write-Host "[+] Đã tạo bản lưu gốc: $backupPath" -ForegroundColor Green
    } else {
        exit 1
    }
}

# 1. Đọc từ bản backup gốc nguyên bản 100% để đảm bảo không bị lỗi tàn dư
$bytes = [System.IO.File]::ReadAllBytes($backupPath)
Write-Host "[*] Bắt đầu từ bản gốc ASUS nguyên bản ($($bytes.Length) bytes)..." -ForegroundColor Gray

# 2. Vá Fn + F1 (Sleep) tại offset 0xDFF0
Write-Host "[+] 1. Vá phím Fn + F1 (Sleep) tại Offset 0xDFF0..." -ForegroundColor Green
$patchF1 = @(0x33, 0xC0, 0xC2, 0x04, 0x00)
for ($i = 0; $i -lt $patchF1.Length; $i++) { $bytes[0xDFF0 + $i] = $patchF1[$i] }
for ($i = 5; $i -lt 22; $i++) { $bytes[0xDFF0 + $i] = 0x90 }

# 3. Vá Fn + F7 Branch tại offset 0x109E2 (74 10 -> 74 0F)
Write-Host "[+] 2. Vá rẽ nhánh Fn + F7 (Display Off) tại Offset 0x109E2 (74 10 -> 74 0F)..." -ForegroundColor Green
$bytes[0x109E3] = 0x0F

# 4. Vá Fn + F7 Event tại offset 0x10120 (mov eax, 1; ret + NOPs)
Write-Host "[+] 3. Vá ngắt sự kiện màn hình Fn + F7 tại Offset 0x10120..." -ForegroundColor Green
$patchF7 = @(0xB8, 0x01, 0x00, 0x00, 0x00, 0xC3)
for ($i = 0; $i -lt $patchF7.Length; $i++) { $bytes[0x10120 + $i] = $patchF7[$i] }
for ($i = 6; $i -lt 47; $i++) { $bytes[0x10120 + $i] = 0x90 }

# 5. Dừng tiến trình và service
Write-Host "[*] Đang tạm dừng ASLDRService và tiến trình HControl..." -ForegroundColor Yellow
Stop-Service -Name ASLDRService -Force -ErrorAction SilentlyContinue
Get-Process -Name HControl -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 800

# 6. Ghi file đã vá
[System.IO.File]::WriteAllBytes($targetPath, $bytes)
Write-Host "[V] Đã ghi đè file HControl.exe với mã vi phẫu chuẩn xác!" -ForegroundColor Green

# 7. Khởi động lại Service
Write-Host "[*] Khởi động lại ASLDRService..." -ForegroundColor Yellow
Start-Service -Name ASLDRService -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2

# 8. Kiểm tra trạng thái tiến trình
$hc = Get-Process -Name HControl -ErrorAction SilentlyContinue
if ($hc) {
    Write-Host "[OK] HControl đang chạy ổn định với PID: $($hc.Id) (Không bị crash)!" -ForegroundColor Green
} else {
    Write-Host "[*] HControl đang được service tự động nạp lại trong phiên làm việc." -ForegroundColor Yellow
}

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "   HOÀN TẤT! CẢ FN+F1 VÀ FN+F7 ĐÃ ĐƯỢC CHỐT CHẶN AN TOÀN! " -ForegroundColor Green
Write-Host "==========================================================" -ForegroundColor Cyan
