#!/usr/bin/env bash

set -e

USER_HOME=$(getent passwd "$SUDO_USER" | cut -d: -f6)
WORKDIR="$USER_HOME/libfprint-build"
OUTPUT="$WORKDIR/output"

if [ "$EUID" -ne 0 ]; then 
  echo "[-] Please run this script with sudo:"
  echo "    sudo ./install.sh"
  exit 1
fi

if [ ! -d "$OUTPUT/usr/local" ]; then
    echo "[-] Build output not found in $OUTPUT/usr/local."
    echo "    Please run the build script first."
    exit 1
fi

echo "[+] Installing libfprint to /usr/local/..."
cp -rv "$OUTPUT/usr/local/"* /usr/local/

echo "[+] Updating linker cache..."
ldconfig

echo "[+] Restarting fprintd service..."
systemctl restart fprintd

echo ""
echo "[SUCCESS] Installation complete!"
echo "Next steps:"
echo "  1. Test fingerprint with: fprintd-enroll && fprintd-verify"
echo "  2. Enable PAM auth: sudo pam-auth-update (Enable Fingerprint authentication)"
echo ""

# Fallback to pure bash read since we are in a simple script
read -p "[?] Do you want to clean up the build repository ($WORKDIR)? [y/N] " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "[+] Cleaning up workspace..."
    rm -rf "$WORKDIR"
    echo "[+] Cleanup complete."
else
    echo "[+] Kept workspace intact."
fi
