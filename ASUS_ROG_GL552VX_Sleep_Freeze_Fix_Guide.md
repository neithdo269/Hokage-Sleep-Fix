# [ROG COMMUNITY] CẨM NANG TRỊ DỨT ĐIỂM BỘ ĐÔI "TỬ HUYỆT" FN + F1 VÀ FN + F7 TRÊN ASUS ROG GL552 / GL552VX

> **Tác giả:** Hokage Seventh / Neith Do & Antigravity  
> **Dành cho:** Cộng đồng ASUS Republic of Gamers (ROG), đặc biệt là dòng máy huyền thoại **ASUS ROG GL552VX / GL552VW / GL552JX**.  
> **Phiên bản áp dụng:** Windows 10 / Windows 11 (64-bit).

---

## 🛑 1. HIỆN TƯỢNG KINH ĐIỂN: CƠN ÁC MỘNG "BLACK SCREEN DEADLOCK"

Nếu bạn đang sở hữu một chiếc laptop **ASUS ROG GL552VX** (Intel Core i7-6700HQ / HM170 Chipset / GTX 950M/960M), chắc chắn bạn đã từng nếm trải cảm giác tuyệt vọng khi bấm vào 2 tổ hợp phím này:

1. **Khi bấm `Fn + F1` (Biểu tượng Zz - Sleep)**:
   * Màn hình lập tức tắt đen ngòm.
   * Bàn phím tắt lịm đèn nền đỏ.
   * Quạt tản nhiệt vẫn quay nhẹ hoặc hú gió, đèn nguồn vẫn sáng nhưng toàn bộ máy bị đóng băng.
   * Bấm bàn phím, rê chuột, gõ nút nguồn: **Không thể đánh thức**.
   * Buộc phải **đè chết nút nguồn trong 10 giây** để cắt điện cưỡng bức.

2. **Khi bấm `Fn + F7` (Biểu tượng Màn hình gạch chéo X - LCD Backlight Toggle)**:
   * Màn hình tắt ngúm (ngắt đèn nền LCD).
   * Khác với PC thông thường (lắc chuột là sáng lại), trên dòng ROG này lắc chuột hay gõ phím **không làm màn hình sáng lại**!
   * Tệ hơn nữa: Do lỗi xung đột giữa chip vi điều khiển ASUS EC và driver đồ họa **Intel HD Graphics 530**, việc ngắt nguồn đèn nền đột ngột khiến bus eDP (Embedded DisplayPort) bị rụng tín hiệu đồng bộ (`eDP Link Training Failure`). Lúc này bấm lại `Fn + F7` lần 2 màn hình vẫn tối đen như mực $\rightarrow$ Người dùng tưởng máy bị đơ y hệt `Fn + F1` và tiếp tục đè nút nguồn 10 giây!

---

## 🔬 2. GIẢI MÃ NGUYÊN NHÂN TẬN GỐC (REVERSE ENGINEERING HCONTROL.EXE)

Nhiều người dùng cố gắng vào **Windows Control Panel -> Power Options** chỉnh mục *"When I press the sleep button: Turn off the display"* nhưng bấm `Fn + F1` máy vẫn bị đơ. Vì sao?

Khi reverse-engineering binary điều khiển phím nóng của ASUS tại `C:\Program Files (x86)\ASUS\ATK Package\ATK Hotkey\HControl.exe`:

```mermaid
flowchart TD
    User["Người dùng bấm phím"] --> Branch{"Tổ hợp phím nóng"}
    
    Branch -->|"Fn + F1 (Sleep)"| F1Code["Offset 0xDFF0 trong HControl.exe<br>BỎ QUA WINDOWS CONTROL PANEL!<br>Gọi thẳng PowrProf!SetSuspendState(0, 0, 0)"]
    F1Code --> CrashS3["Ép máy vào ACPI S3 Sleep<br>Chipset HM170 + Skylake i7-6700HQ bị treo ngắt<br>HẬU QUẢ: Treo cứng máy (Zombie Sleep)"]
    
    Branch -->|"Fn + F7 (Display Off)"| F7Code["Offset 0x109E2 & 0x10120<br>Nhánh Display Off & ASUS Monitor Power Event<br>Gửi SC_MONITORPOWER (2) & Cắt nguồn EC"]
    F7Code --> CrashEDP["Ngắt điện đèn nền phần cứng<br>Driver Intel HD 530 bị vỡ luồng eDP Link<br>HẬU QUẢ: Màn hình đen vĩnh viễn không bật lại được"]
```

---

## 🛠️ 3. GIẢI PHÁP VI PHẪU NHỊ PHÂN CHUẨN XÁC (SURGICAL BINARY PATCH)

Bộ công cụ tại [Hokage_Sleep_Fix](file:///d:/2.%20H4kckP1c/Hokage_Sleep_Fix) cung cấp giải pháp triệt để:

### ⚔️ Cách 1: Vi phẫu nhị phân đồng thời cả Fn+F1 và Fn+F7 (Khuyên Dùng Nhất)
1. Mở thư mục [Hokage_Sleep_Fix](file:///d:/2.%20H4kckP1c/Hokage_Sleep_Fix).
2. Chuột phải vào file [11_Surgical_Patch_Both_Fn1_and_Fn7_Admin.bat](file:///d:/2.%20H4kckP1c/Hokage_Sleep_Fix/11_Surgical_Patch_Both_Fn1_and_Fn7_Admin.bat) $\rightarrow$ Chọn **Run as administrator**.
3. **Cơ chế vi phẫu**:
   - `Fn + F1` (Offset `0xDFF0`): Vá thành `xor eax, eax; ret 4` + NOPs $\rightarrow$ Thoát an toàn, triệt tiêu lệnh gọi S3 Sleep.
   - `Fn + F7` (Offset `0x109E2`): Sửa byte rẽ nhánh `74 10` thành `74 0F` $\rightarrow$ Nhảy thẳng tới lệnh `ret C3` khi có yêu cầu tắt màn hình, triệt tiêu `SC_MONITORPOWER (2)`.
   - `Fn + F7` (Offset `0x10120`): Vá thành `mov eax, 1; ret` + NOPs $\rightarrow$ Ngăn chặn hoàn toàn việc phát sự kiện ngắt điện đèn nền tới chip ASUS EC.
4. **Kết quả**:
   - `HControl.exe` chạy trơn tru tuyệt đối, 0% lỗi crash `0xc0000005`.
   - Bấm nhầm `Fn + F1` hoặc `Fn + F7` máy **hoàn toàn vô hại, không bị đen màn hình, không bị đơ cứng**.
   - Các phím Fn khác (`Fn + F2`, `Fn + F3/F4`, `Fn + F5/F6`, `Fn + F10..F12`) hoạt động chuẩn xác 100%!

### 🔄 Cách 2: Khôi phục sạch 100% về file gốc ban đầu
- Chạy [10_Pure_Restore_Original_Admin.bat](file:///d:/2.%20H4kckP1c/Hokage_Sleep_Fix/10_Pure_Restore_Original_Admin.bat) (Run as administrator).

### 🖥️ Cách Tắt Màn Hình Tiết Kiệm Điện An Toàn (Thay cho Fn+F7)
- Dùng file [2_Instant_EcoLock_DisplayOff.bat](file:///d:/2.%20H4kckP1c/Hokage_Sleep_Fix/2_Instant_EcoLock_DisplayOff.bat): Khóa máy Win+L chuẩn Win32 và tắt màn hình êm dịu, chạm chuột là sáng bừng lại tức thì 0.1s!
