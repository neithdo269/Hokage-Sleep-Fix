#!/usr/bin/env bash
# ==============================================================================
# Hokage Sleep Fix - macOS (Hackintosh / OpenCore) Edition
# Target: ASUS ROG GL552VX (Skylake i7-6700HQ / Intel HD 530 / GTX 950M)
# ==============================================================================
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "[!] Please run as root: sudo bash $0"
    exit 1
fi

echo "=========================================================="
echo "  HOKAGE SLEEP FIX - macOS / HACKINTOSH (GL552VX)         "
echo "=========================================================="

# 1. Disable S3 Sleep, Hibernation, Standby, AutoPowerOff & PowerNap
pmset -a hibernatemode 0
pmset -a standby 0
pmset -a autopoweroff 0
pmset -a powernap 0
pmset -a proximitywake 0
pmset -a tcpkeepalive 0
pmset -a sleep 0
pmset -a disablesleep 1

echo "[+] Configured pmset (hibernatemode=0, standby=0, disablesleep=1)"
pmset -g

echo ""
echo "=========================================================="
echo "  IMPORTANT OpenCore config.plist Boot-Args Reminder:     "
echo "    -wegnoegpu igfxfw=2 igfxonln=1                        "
echo "  (Disables GTX 950M Optimus & prevents HD 530 eDP black  "
echo "   screen on display wake / lid reopen)                   "
echo "=========================================================="
