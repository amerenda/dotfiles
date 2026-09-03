#!/bin/bash
# Setup evremap: remaps Caps Lock -> Escape on galp12
# Run as root: sudo bash setup-evremap.sh

set -euo pipefail

CONF_FILE="/etc/evremap.toml"

echo ">> Writing config to $CONF_FILE..."

cat > "$CONF_FILE" << 'TOML'
device_name = "AT Translated Set 2 keyboard"
phys = "isa0060/serio0/input0"

[[remap]]
input = ["KEY_CAPSLOCK"]
output = ["KEY_ESC"]
TOML

# Check if service file needs updating (AUR package expects /etc/evremap.toml)
if ! grep -q "/etc/evremap.toml" /usr/lib/systemd/system/evremap.service 2>/dev/null; then
    echo ">> Updating systemd service to point to /etc/evremap.toml..."
    sed -i 's|/etc/evremap\.toml|-d 0' /usr/lib/systemd/system/evremap.service
fi

echo ">> Enabling and starting evremap service..."
systemctl daemon-reload
systemctl enable --now evremap.service

if systemctl is-active --quiet evremap; then
    echo ">> Done! Caps Lock -> Escape is now active."
else
    echo "!! Service failed to start. Check: sudo journalctl -u evremap -n 20"
    exit 1
fi
