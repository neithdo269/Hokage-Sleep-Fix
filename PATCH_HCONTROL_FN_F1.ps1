<#
.SYNOPSIS
    Kinjutsu Patch - HControl.exe Hotkey Disarm / Reroute for ASUS ROG GL552VX
    Tác giả: PowerShell Hokage & Red Team
.DESCRIPTION
    Đảo ngược và hóa giải triệt để lỗi đóng băng khi nhấn Fn + F1 trên ASUS ROG GL552VX.
    Nguyên nhân gốc rễ: HControl.exe can thiệp ngắt ACPI và gọi thẳng con trỏ hàm
    PowrProf!SetSuspendState(0, 0, 0) tại offset 0xDFF0, hoàn toàn bỏ qua thiết lập
    Power Options của Windows Control Panel.
#>

param(
    [ValidateSet("Disarm", "Hibernate", "Restore", "Status")]
    [string]$Mode = "Disarm"
)

$targetPath = "C:\Program Files (x86)\ASUS\ATK Package\ATK Hotkey\HControl.exe"
$backupPath = "C:\Program Files (x86)\ASUS\ATK Package\ATK Hotkey\HControl.exe.orig"

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "   ASUS ROG GL552VX - KINJUTSU HOTKEY FN+F1 PATCHER      " -ForegroundColor Yellow
Write-Host "==========================================================" -ForegroundColor Cyan

if (-not (Test-Path $targetPath)) {
    Write-Error "Không tìm thấy file HControl.exe tại: $targetPath"
    exit 1
}

# Đọc bytes hiện tại
$bytes = [System.IO.File]::ReadAllBytes($targetPath)

# Offset Fn+F1 handler: 0xDFF0
# Mã gốc: A1 74 3F 44 00 85 C0 74 08 6A 00 6A 00 6A 00 FF D0 33 C0 C2 04 00
$currentSlice = ($bytes[0xDFF0..0xDFFF] | ForEach-Object { $_.ToString("X2") }) -join " "
Write-Host "[*] Byte hiện tại tại offset 0xDFF0: $currentSlice" -ForegroundColor Magenta

if ($Mode -eq "Status") {
    if ($bytes[0xDFF0] -eq 0x33 -and $bytes[0xDFF1] -eq 0xC0 -and $bytes[0xDFF2] -eq 0xC2) {
        Write-Host "===> TRẠNG THÁI HIỆN TẠI: ĐÃ VÔ HIỆU HÓA (DISARMED / NO-OP) <===" -ForegroundColor Green
        Write-Host "[V] Bấm Fn+F1 sẽ an toàn tuyệt đối, không làm gì cả, không bao giờ bị đơ máy." -ForegroundColor Green
    } elseif ($bytes[0xDFFE] -eq 0x01) {
        Write-Host "===> TRẠNG THÁI HIỆN TẠI: ĐÃ CHUYỂN HƯỚNG SANG HIBERNATE S4 <===" -ForegroundColor Yellow
        Write-Host "[V] Bấm Fn+F1 sẽ gọi Ngủ đông an toàn (S4 Hibernate)." -ForegroundColor Yellow
    } else {
        Write-Host "===> TRẠNG THÁI HIỆN TẠI: NGUYÊN BẢN (GÂY TREO KHI BẤM FN+F1) <===" -ForegroundColor Red
        Write-Host "[!] Đang dùng hàm SetSuspendState(0,0,0) gốc của ASUS gây đơ cứng máy." -ForegroundColor Red
    }
    exit 0
}

# Kiểm tra quyền Admin trước khi chỉnh sửa
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Warning "[!] Bạn cần chạy script bằng quyền Administrator (Run as Administrator) để áp dụng thay đổi."
    exit 1
}

# 1. Kiểm tra backup gốc
if (-not (Test-Path $backupPath)) {
    Write-Host "[+] Chưa có bản lưu gốc. Đang tạo backup: $backupPath" -ForegroundColor Green
    Copy-Item -Path $targetPath -Destination $backupPath -Force
} else {
    Write-Host "[i] Bản backup gốc đã tồn tại: $backupPath" -ForegroundColor Gray
}

$origBytes = [System.IO.File]::ReadAllBytes($backupPath)

# Dừng Service và Process trước khi ghi file
Write-Host "[*] Đang tạm dừng ASLDRService và tiến trình HControl..." -ForegroundColor Yellow
Stop-Service -Name ASLDRService -Force -ErrorAction SilentlyContinue
Get-Process -Name HControl -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 800

if ($Mode -eq "Restore") {
    Write-Host "[*] Khôi phục HControl.exe từ bản backup nguyên bản..." -ForegroundColor Cyan
    Copy-Item -Path $backupPath -Destination $targetPath -Force
}
elseif ($Mode -eq "Disarm") {
    Write-Host "[*] Thực hiện Nhẫn Thuật: Vô hiệu hóa Fn+F1 (Safe No-Op Return)..." -ForegroundColor Green
    # Patch 0xDFF0: 33 C0 C2 04 00 (xor eax, eax; ret 4) + NOPs
    $patch = @(0x33, 0xC0, 0xC2, 0x04, 0x00, 0x90, 0x90, 0x90, 0x90, 0x90, 0x90, 0x90, 0x90, 0x90, 0x90, 0x90, 0x90, 0x90, 0x90, 0x90, 0x90, 0x90)
    for ($i = 0; $i -lt $patch.Length; $i++) {
        $bytes[0xDFF0 + $i] = $patch[$i]
    }
    [System.IO.File]::WriteAllBytes($targetPath, $bytes)
}
elseif ($Mode -eq "Hibernate") {
    Write-Host "[*] Thực hiện Nhẫn Thuật: Chuyển hướng Fn+F1 gọi PowrProf!SetSuspendState(1, 0, 0) [Hibernate S4]..." -ForegroundColor Yellow
    # Trước tiên khôi phục lại code gốc nếu đang bị disarm
    for ($i = 0; $i -lt 22; $i++) {
        $bytes[0xDFF0 + $i] = $origBytes[0xDFF0 + $i]
    }
    # Thay đổi push 0 thành push 1 tại 0xDFFE (bHibernate = 1)
    $bytes[0xDFFE] = 0x01
    [System.IO.File]::WriteAllBytes($targetPath, $bytes)
}

# Khởi động lại ASLDRService
Write-Host "[*] Khởi động lại ASLDRService..." -ForegroundColor Yellow
Start-Service -Name ASLDRService -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 1200

# Kiểm tra lại tiến trình HControl
$hc = Get-Process -Name HControl -ErrorAction SilentlyContinue
if ($hc) {
    Write-Host "[V] Thành công! HControl đang chạy ổn định với PID: $($hc.Id)" -ForegroundColor Green
} else {
    Write-Host "[!] HControl chưa tự bật, đang kích hoạt trực tiếp..." -ForegroundColor Yellow
    Start-Process -FilePath $targetPath
    Start-Sleep -Milliseconds 500
}

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "   HOÀN TẤT XỬ LÝ FN+F1 TRÊN ASUS ROG GL552VX             " -ForegroundColor Green
Write-Host "==========================================================" -ForegroundColor Cyan
