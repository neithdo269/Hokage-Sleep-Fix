#!/usr/bin/env bash
# ==============================================================================
# Hokage Sleep Fix - Linux Edition (ASUS ROG GL552VX / Skylake HM170)
# Fixes: Fn+F1 (S3 Sleep Freeze), Fn+F7 (eDP Link Failure), Lid Close Deadlock
# ==============================================================================
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "[!] Please run as root: sudo bash $0"
    exit 1
fi

echo "=========================================================="
echo "  HOKAGE SLEEP FIX - LINUX (ASUS ROG GL552VX / SKYLAKE)   "
echo "=========================================================="

# 1. Configure systemd-logind (Ignore Lid Close, Remap Suspend Key to Lock)
LOGIND_DROPIN="/etc/systemd/system/systemd-logind.service.d"
LOGIND_CONF="/etc/systemd/logind.conf.d/99-gl552vx-no-sleep.conf"
mkdir -p /etc/systemd/logind.conf.d
cat > "$LOGIND_CONF" << 'EOF'
[Login]
HandleSuspendKey=lock
HandleSuspendKeyLongPress=lock
HandleHibernateKey=ignore
HandleLidSwitch=ignore
HandleLidSwitchExternalPower=ignore
HandleLidSwitchDocked=ignore
IdleAction=ignore
EOF
echo "[+] Wrote $LOGIND_CONF"

# 2. Mask systemd sleep/suspend targets to prevent accidental S3 freeze
systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target
echo "[+] Masked sleep.target, suspend.target, hibernate.target, hybrid-sleep.target"

# 3. Install udev hwdb rule to neutralize Fn+F1 (Sleep) & Fn+F7 (Display Off)
if [[ -f "$(dirname "$0")/90-asus-gl552vx-hotkeys.hwdb" ]]; then
    cp "$(dirname "$0")/90-asus-gl552vx-hotkeys.hwdb" /etc/udev/hwdb.d/90-asus-gl552vx-hotkeys.hwdb
    systemd-hwdb update
    udevadm trigger
    echo "[+] Installed udev hwdb hotkey override & reloaded hwdb"
fi

# 4. Patch GRUB kernel parameters (i915.enable_psr=0, pcie_aspm=off, acpi_osi)
GRUB_FILE="/etc/default/grub"
if [[ -f "$GRUB_FILE" ]]; then
    cp "$GRUB_FILE" "${GRUB_FILE}.bak.$(date +%Y%m%d%H%M%S)"
    PARAMS=("i915.enable_psr=0" "pcie_aspm=off")
    for p in "${PARAMS[@]}"; do
        if ! grep -q "$p" "$GRUB_FILE"; then
            sed -i "s/\(GRUB_CMDLINE_LINUX_DEFAULT=\"[^\"]*\)\"/\1 $p\"/" "$GRUB_FILE"
            echo "[+] Added $p to GRUB_CMDLINE_LINUX_DEFAULT"
        else
            echo "[i] $p already present in GRUB"
        fi
    done
    if command -v update-grub >/dev/null 2>&1; then
        update-grub
    elif command -v grub2-mkconfig >/dev/null 2>&1; then
        grub2-mkconfig -o /boot/grub2/grub.cfg
    fi
fi

systemctl restart systemd-logind
echo "=========================================================="
echo "  DONE! Reboot once so kernel parameters take full effect."
echo "=========================================================="
