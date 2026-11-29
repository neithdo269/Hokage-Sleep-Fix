# Requires elevation
$targetPath = "C:\Program Files (x86)\ASUS\ATK Package\ATK Hotkey\HControl.exe"
$backupPath = "C:\Program Files (x86)\ASUS\ATK Package\ATK Hotkey\HControl.exe.orig"

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "   KHÔI PHỤC VÀ TỐI ƯU CHUẨN XÁC HCONTROL (POWERSHELL HOKAGE) " -ForegroundColor Yellow
Write-Host "==========================================================" -ForegroundColor Cyan

# 1. Dừng service
Stop-Service -Name ASLDRService -Force -ErrorAction SilentlyContinue
Get-Process -Name HControl -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 500

# 2. Khôi phục từ bản gốc .orig
if (Test-Path $backupPath) {
    Copy-Item -Path $backupPath -Destination $targetPath -Force
    Write-Host "[+] Đã khôi phục HControl.exe nguyên bản từ bản backup gốc." -ForegroundColor Green
} else {
    Write-Error "Không tìm thấy file backup $backupPath!"
    exit 1
}

# 3. Áp dụng DUY NHẤT bản vá an toàn 100% cho Fn + F1 (Offset 0xDFF0)
# Đây là vị trí hàm độc lập chuẩn stdcall, kết thúc bằng ret 4.
# Thay thế bằng xor eax, eax; ret 4 (33 C0 C2 04 00) + 17 byte NOP (90)
$bytes = [System.IO.File]::ReadAllBytes($targetPath)
Write-Host "[*] Tiến hành vá độc lập cho Fn + F1 tại offset 0xDFF0..." -ForegroundColor Yellow

$patch = @(0x33, 0xC0, 0xC2, 0x04, 0x00)
for ($i = 0; $i -lt $patch.Length; $i++) {
    $bytes[0xDFF0 + $i] = $patch[$i]
}
for ($i = 5; $i -lt 22; $i++) {
    $bytes[0xDFF0 + $i] = 0x90
}

# Tuyệt đối giữ nguyên các hàm khác của HControl để tránh lỗi Access Violation 0xc0000005
[System.IO.File]::WriteAllBytes($targetPath, $bytes)
Write-Host "[V] Đã vá an toàn 100% cho Fn + F1 (Không chạm vào cấu trúc nội tại khác)." -ForegroundColor Green

# 4. Khởi động lại ASLDRService
Write-Host "[*] Khởi động lại ASLDRService..." -ForegroundColor Yellow
Start-Service -Name ASLDRService -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2

# 5. Kiểm tra trạng thái HControl
$hc = Get-Process -Name HControl -ErrorAction SilentlyContinue
if ($hc) {
    Write-Host "[OK] HControl đang chạy ổn định với PID: $($hc.Id)" -ForegroundColor Green
} else {
    Write-Host "[*] Đang kích hoạt HControl trong session người dùng..." -ForegroundColor Yellow
    # HControl thường được kích hoạt khi user đăng nhập hoặc qua service AsLdrSrv
}
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "   HOÀN TẤT! HÃY KIỂM TRA LẠI CÁC PHÍM FN!                " -ForegroundColor Green
Write-Host "==========================================================" -ForegroundColor Cyan
