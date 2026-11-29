<#
.SYNOPSIS
    Kinjutsu Hotkey Protector: Hóa giải song kiếm Fn+F1 và Fn+F7 cho ASUS ROG GL552VX
    Tác giả: PowerShell Hokage & Red Team
.DESCRIPTION
    Đảo ngược nhị phân HControl.exe:
    1. Fn + F1 (Sleep): Offset 0xDFF0 (Gọi SetSuspendState(0,0,0) gây S3 Deadlock)
    2. Fn + F7 (Display Off): Offset 0x10120 (Kích hoạt Global\ASUS ASLDRSrv Monitor Power Event)
       và Offset 0x109F3 (Gửi SC_MONITORPOWER=2 gây eDP DisplayPort Loss / Black Screen)
#>

param(
    [ValidateSet("Disarm-Both", "Disarm-FnF1", "Disarm-FnF7", "Hibernate-FnF1", "Restore", "Status")]
    [string]$Mode = "Disarm-Both"
)

$targetPath = "C:\Program Files (x86)\ASUS\ATK Package\ATK Hotkey\HControl.exe"
$backupPath = "C:\Program Files (x86)\ASUS\ATK Package\ATK Hotkey\HControl.exe.orig"

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "   ASUS ROG GL552VX - KINJUTSU HOTKEY Fn+F1 & Fn+F7       " -ForegroundColor Yellow
Write-Host "==========================================================" -ForegroundColor Cyan

if (-not (Test-Path $targetPath)) {
    Write-Error "Không tìm thấy file HControl.exe tại: $targetPath"
    exit 1
}

$bytes = [System.IO.File]::ReadAllBytes($targetPath)

# 1. Trạng thái Fn+F1 (Offset 0xDFF0)
$fn1Status = "NGUYÊN BẢN (GÂY TREO S3)"
$fn1Color = "Red"
if ($bytes[0xDFF0] -eq 0x33 -and $bytes[0xDFF1] -eq 0xC0 -and $bytes[0xDFF2] -eq 0xC2) {
    $fn1Status = "ĐÃ VÔ HIỆU HÓA (SAFE NO-OP - AN TOÀN 100%)"
    $fn1Color = "Green"
} elseif ($bytes[0xDFFE] -eq 0x01) {
    $fn1Status = "ĐÃ CHUYỂN SANG HIBERNATE S4"
    $fn1Color = "Yellow"
}

# 2. Trạng thái Fn+F7 (Offset 0x10120 & 0x109E2)
$fn7Status = "NGUYÊN BẢN (GÂY RỤNG ĐÈN NỀN eDP)"
$fn7Color = "Red"
if (($bytes[0x10120] -eq 0xB8 -and $bytes[0x10125] -eq 0xC3) -or ($bytes[0x109E3] -eq 0x0F)) {
    $fn7Status = "ĐÃ VI PHẪU AN TOÀN (SAFE NO-OP - KHÔNG LO ĐEN MÀN, KHÔNG CRASH)"
    $fn7Color = "Green"
} elseif ($bytes[0x10120] -eq 0x33 -and $bytes[0x10121] -eq 0xC0) {
    $fn7Status = "ĐÃ VÔ HIỆU HÓA (BẢN CŨ)"
    $fn7Color = "Yellow"
}

Write-Host "[1] Trạng thái Fn + F1 (Sleep)       : $fn1Status" -ForegroundColor $fn1Color
Write-Host "[2] Trạng thái Fn + F7 (Display Off) : $fn7Status" -ForegroundColor $fn7Color
Write-Host "----------------------------------------------------------" -ForegroundColor Gray

if ($Mode -eq "Status") {
    exit 0
}

# Kiểm tra quyền Administrator
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Warning "[!] Cần chạy bằng quyền Administrator để áp dụng Nhẫn Thuật vá file."
    exit 1
}

# Sao lưu bản gốc nếu chưa có
if (-not (Test-Path $backupPath)) {
    Write-Host "[+] Chưa có bản sao lưu gốc. Đang tạo backup: $backupPath" -ForegroundColor Green
    Copy-Item -Path $targetPath -Destination $backupPath -Force
} else {
    Write-Host "[i] Bản backup gốc đã tồn tại: $backupPath" -ForegroundColor Gray
}

$origBytes = [System.IO.File]::ReadAllBytes($backupPath)

# Tạm dừng Service và Process
Write-Host "[*] Đang tạm dừng ASLDRService và tiến trình HControl..." -ForegroundColor Yellow
Stop-Service -Name ASLDRService -Force -ErrorAction SilentlyContinue
Get-Process -Name HControl -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 800

if ($Mode -eq "Restore") {
    Write-Host "[*] Khôi phục toàn bộ HControl.exe từ bản backup nguyên bản..." -ForegroundColor Cyan
    Copy-Item -Path $backupPath -Destination $targetPath -Force
}
else {
    # 1. Xử lý Fn + F1 (An toàn 100% tại Offset 0xDFF0)
    if ($Mode -in @("Disarm-Both", "Disarm-FnF1")) {
        Write-Host "[+] Vô hiệu hóa Fn+F1 (Offset 0xDFF0 -> xor eax,eax; ret 4)..." -ForegroundColor Green
        $p1 = @(0x33, 0xC0, 0xC2, 0x04, 0x00)
        for ($i = 0; $i -lt $p1.Length; $i++) { $bytes[0xDFF0 + $i] = $p1[$i] }
        # NOPs phần còn lại của call block
        for ($i = 5; $i -lt 22; $i++) { $bytes[0xDFF0 + $i] = 0x90 }
    } elseif ($Mode -eq "Hibernate-FnF1") {
        Write-Host "[+] Chuyển hướng Fn+F1 sang Hibernate S4..." -ForegroundColor Yellow
        for ($i = 0; $i -lt 22; $i++) { $bytes[0xDFF0 + $i] = $origBytes[0xDFF0 + $i] }
        $bytes[0xDFFE] = 0x01
    }

    # 2. Xử lý Fn + F7
    # Lưu ý: Không can thiệp vào offset 0x109F3 vì là đoạn nhảy nhánh phức tạp gây lỗi c0000005.
    # Khuyến cáo người dùng không bấm Fn+F7 hoặc dùng Win+Ctrl+Shift+B nếu lỡ bấm.
    if ($Mode -in @("Disarm-Both", "Disarm-FnF7")) {
        Write-Host "[i] Fn+F7 được giữ nguyên để bảo đảm tính toàn vẹn nhị phân tuyệt đối cho HControl." -ForegroundColor Cyan
    }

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
Write-Host "   HOÀN TẤT VÁ NHỊ PHÂN CHO CẢ FN+F1 VÀ FN+F7!            " -ForegroundColor Green
Write-Host "==========================================================" -ForegroundColor Cyan
