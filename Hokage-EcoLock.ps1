# ==============================================================================
# 🥋 SHINOBI INSTANT LOCK & SCREEN OFF: Hokage-EcoLock.ps1
# Safe, 0-freeze alternative to buggy S3 sleep for ASUS GL552 + Hyper-V
# ==============================================================================

# 1. Lock the workstation (Protects your session)
rundll32.exe user32.dll,LockWorkStation

Start-Sleep -Milliseconds 500

# 2. Broadcast WM_SYSCOMMAND SC_MONITORPOWER (2 = turn display OFF)
# Uses SendMessage to instruct Windows graphics driver to power down all display panels
$signature = @"
[DllImport("user32.dll")]
public static extern int SendMessage(int hWnd, int hMsg, int wParam, int lParam);
"@
$SendMessage = Add-Type -MemberDefinition $signature -Name "Win32SendMessage" -Namespace "HokageWin32" -PassThru

# HWND_BROADCAST = 0xFFFF, WM_SYSCOMMAND = 0x0112, SC_MONITORPOWER = 0xF170, 2 = Power Off
$SendMessage::SendMessage(0xFFFF, 0x0112, 0xF170, 2)
