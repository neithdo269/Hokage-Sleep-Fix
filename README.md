# ⚔️ Hokage Sleep Fix — ASUS ROG GL552VX / Skylake Black Screen Deadlock & Hotkey Fix

![Hokage Sleep Fix Banner](images/Hokage_Sleep_Fix_Banner.png)

[![Support on Gumroad](https://img.shields.io/badge/Support%20on-Gumroad-ff90e8?style=for-the-badge&logo=gumroad&logoColor=black)](https://thienav.gumroad.com/l/hackerred-cyberpunk-hud-suite?wanted=true)
[![GitHub Stars](https://img.shields.io/github/stars/neithdo269/Hokage-Sleep-Fix?style=for-the-badge&color=crimson)](https://github.com/neithdo269/Hokage-Sleep-Fix)

> **A complete Reverse-Engineering, Red Team DLL Proxy (IAT Hook), Binary Patch, and ACPI Lid Fix toolkit** for the infamous **"Black Screen Deadlock"** on **ASUS ROG GL552VX / GL552VW / GL552JX** (Intel Skylake i7-6700HQ / HM170 Chipset / Intel HD 530 + GTX 950M/960M) running Windows 10 / Windows 11.

💡 **Want the full offline Cyberpunk HUD & 4K Wallpaper Suite?** Grab [**HackerRed Cyberpunk HUD Suite**](https://thienav.gumroad.com/l/hackerred-cyberpunk-hud-suite?wanted=true) on Gumroad to support this open-source project!

---

## 🛑 The Problem (3 Root Causes of Black Screen Deadlock)

If you own an **ASUS ROG GL552VX** (or similar Skylake-era ASUS laptop with `ATK Package` / `HControl.exe`), you have likely experienced forced 10-second hard resets caused by three separate triggers:

1. **`Fn + F1` (Sleep / Zz):**
   - `HControl.exe` bypasses Windows Control Panel Power Options and dynamically resolves `PowrProf.dll!SetSuspendState(0, 0, 0)` (at offset `0xDFF0`), forcing the HM170 + Skylake platform into broken **ACPI S3 Sleep** → **Zombie Sleep Freeze** (fans/power LED stay on, screen/keyboard dead, impossible to wake).
2. **`Fn + F7` (LCD Backlight Off):**
   - `HControl.exe` fires `Global\ASUS ASLDRSrv Monitor Power Event` (offset `0x10120`) to cut hardware backlight power via the ASUS Embedded Controller (EC) and broadcasts `SC_MONITORPOWER = 2` (offset `0x109E2`).
   - On Intel HD Graphics 530, cutting EC backlight power causes an **eDP Link Training Failure** — moving the mouse or pressing `Fn + F7` again will **never** turn the screen back on.
3. **Closing the Laptop Lid (`ACPI Lid` + `UNATTENDSLEEP`):**
   - Even with *Lid Close Action = Do Nothing*, Windows keeps `System unattended sleep timeout (UNATTENDSLEEP)` at **120 seconds** by default and `ACPI\PNP0C0D` (`ACPI Lid`) signals the Intel HD 530 driver to drop the eDP link when closed for extended periods → black screen on reopen (`Kernel-Power` Event ID `41` after forced hard reset).

---

## 🛡️ Architecture & Solutions Included

```mermaid
flowchart TD
    Trigger["User / Hardware Trigger"] --> F1["Fn + F1 (Sleep)"]
    Trigger --> F7["Fn + F7 (Display Off)"]
    Trigger --> Lid["Close the Lid (Long Idle)"]

    F1 -->|"RedTeam_Hook (USERENV.dll IAT Hook)"| H1["Intercept PowrProf!SetSuspendState<br>-> LockWorkStation / Hibernate / NoOp"]
    F7 -->|"RedTeam_Hook (USERENV.dll IAT Hook)"| H2["Block ASUS ASLDRSrv Monitor Power Event<br>-> Safe Win32 EcoLock (wake on mouse move)"]
    Lid -->|"Fix_Lid_Close_Deadlock_Admin.bat"| H3["UNATTENDSLEEP=0, ASPM=0, VIDEOCONLOCK=0<br>+ Disable ACPI\\PNP0C0D (ACPI Lid)"]
```

### 🔥 Method 1 (Recommended — Red Team Memory Approach): DLL Proxy + IAT Hook
Located in [`RedTeam_Hook/`](RedTeam_Hook/):
- **Zero-Modification on Disk:** Restores `HControl.exe` to its **100% original signed ASUS binary** (`HControl.exe.orig`).
- **DLL Search Order Hijacking:** Places a lightweight 32-bit [`USERENV.dll`](RedTeam_Hook/USERENV.dll) proxy (non-KnownDLL) in `C:\Program Files (x86)\ASUS\ATK Package\ATK Hotkey\`, forwarding `CreateEnvironmentBlock` and `DestroyEnvironmentBlock` to `SysWOW64\userenv.dll`.
- **Runtime IAT Hooks** (active only inside `HControl.exe`):
  - `KERNEL32.dll!GetProcAddress` → intercepts dynamic lookup of `SetSuspendState` (`Fn + F1`).
  - `KERNEL32.dll!OpenEventA` → blocks `Global\ASUS ASLDRSrv Monitor Power Event` (`Fn + F7` EC backlight cut).
  - `USER32.dll!PostMessageA` & `SendMessageA` → intercepts `WM_SYSCOMMAND` + `SC_MONITORPOWER (2)` (`Fn + F7`).
- **Instant Reconfiguration without Recompiling:** Edit [`RedTeam_Hook/HControlHook.ini`](RedTeam_Hook/HControlHook.ini):
  ```ini
  [Hotkeys]
  ; Options: NoOp | Lock | Hibernate | EcoLock
  FnF1=Lock

  ; Options: NoOp | Win32DisplayOff | EcoLock | Original
  FnF7=EcoLock
  ```

### ⚔️ Method 2 (Disk Approach): Surgical Binary Patch
- [`11_Surgical_Patch_Both_Fn1_and_Fn7_Admin.bat`](11_Surgical_Patch_Both_Fn1_and_Fn7_Admin.bat) → calls [`SURGICAL_PATCH_BOTH_FN1_AND_FN7.ps1`](SURGICAL_PATCH_BOTH_FN1_AND_FN7.ps1) to patch `HControl.exe` at offsets `0xDFF0`, `0x109E2`, and `0x10120` directly from `HControl.exe.orig`.
- [`10_Pure_Restore_Original_Admin.bat`](10_Pure_Restore_Original_Admin.bat) → restores original `HControl.exe`.
- [`7_Check_HControl_Status.bat`](7_Check_HControl_Status.bat) → checks current patch status.

### 🧲 Method 3: Lid Close Deadlock Fix
- [`Fix_Lid_Close_Deadlock_Admin.bat`](Fix_Lid_Close_Deadlock_Admin.bat) → sets `UNATTENDSLEEP=0`, `LIDACTION=0`, `VIDEOCONLOCK=0`, `ASPM=0`, and disables `ACPI\PNP0C0D` (`ACPI Lid`). Pair with `Fn + F7` (`EcoLock`) before closing the lid for long periods.
- [`Restore_ACPI_Lid_Admin.bat`](Restore_ACPI_Lid_Admin.bat) → re-enables `ACPI Lid` anytime.

---

## 🐧 Linux & 🍎 macOS (Hackintosh) Fixes

The same Skylake HM170 + Intel HD 530 eDP + ASUS WMI bugs also affect **Linux** and **macOS (OpenCore)** on the GL552VX:

### 🐧 Linux ([`Linux_Fix/`](Linux_Fix/))
- **Fix Script:** `sudo bash Linux_Fix/fix_gl552vx_linux.sh`
  - **Systemd & Lid Close:** Configures `/etc/systemd/logind.conf.d/99-gl552vx-no-sleep.conf` (`HandleSuspendKey=lock`, `HandleLidSwitch=ignore`, `IdleAction=ignore`) and masks `sleep.target` / `suspend.target` / `hibernate.target`.
  - **Hotkey Override (`udev`):** Installs [`Linux_Fix/90-asus-gl552vx-hotkeys.hwdb`](Linux_Fix/90-asus-gl552vx-hotkeys.hwdb) to remap `Asus WMI hotkeys` `Fn+F1` (`0x5e`) → `screenlock` and neutralize `Fn+F7` (`0x6c`).
  - **Kernel Parameters (GRUB):** Adds `i915.enable_psr=0` (prevents Intel HD 530 eDP link training failure after display off) and `pcie_aspm=off` (prevents HM170 PCIe freeze).

### 🍎 macOS / Hackintosh ([`macOS_Hackintosh_Fix/`](macOS_Hackintosh_Fix/))
- **Fix Script:** `sudo bash macOS_Hackintosh_Fix/fix_gl552vx_macos.sh`
  - Configures `pmset` (`hibernatemode 0`, `standby 0`, `autopoweroff 0`, `powernap 0`, `disablesleep 1`) to eliminate S3 wake panics and lid-close freezes.
  - **OpenCore `config.plist` `boot-args`:** Add `-wegnoegpu igfxfw=2 igfxonln=1` (disables unsupported GTX 950M Optimus dGPU via WhateverGreen and forces Intel HD 530 eDP online on display wake).

---

## 🚀 Quick Start

1. **Deploy Red Team DLL Proxy + IAT Hook (Run as Administrator):**
   ```bat
   RedTeam_Hook\Deploy_RedTeam_Hook_Admin.bat
   ```
2. **Fix Lid Close Black Screen Deadlock (Run as Administrator):**
   ```bat
   Fix_Lid_Close_Deadlock_Admin.bat
   ```
3. **Optional — Build `USERENV.dll` from source** (requires MSVC x86 Build Tools):
   ```bat
   RedTeam_Hook\build_proxy.bat
   ```
4. **Optional — Run 10x Proxy Verification Test:**
   ```bat
   RedTeam_Hook\test_10x.exe
   ```

---

## 🤝 Contributing (Other Laptop Models & Versions)

Have a different ASUS ROG / TUF / ZenBook model or a different `HControl.exe` version with similar `Fn + F1` / `Fn + F7` / Lid Close issues? **Contributions are welcome!**

1. **Fork** this repository and create a feature branch (`git checkout -b fix/your-laptop-model`).
2. **If your `HControl.exe` uses different offsets or imported DLLs:**
   - Check if `RedTeam_Hook` (`USERENV.dll` IAT Hook) already works out of the box (IAT hooking is **offset-independent** across `HControl.exe` versions!).
   - If your model uses a different ATK event name or binary, document your `HControl.exe` version, PE architecture (x86/x64), and findings in a PR.
3. **Open a Pull Request** with:
   - Exact laptop model, chipset/GPU, and Windows version.
   - `HControl.exe` version & SHA256 (do **not** commit proprietary ASUS binaries).
   - Test results confirming all other `Fn` keys remain functional.

---

## ⚠️ Disclaimer
This project is provided for educational, reverse-engineering, and hardware bug-remediation purposes on your own devices. Always keep a backup of original system files (`HControl.exe.orig`).
