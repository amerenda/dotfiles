#!/usr/bin/env bash
# hyprpaper (this build) doesn't reliably parse preload/wallpaper lines from
# hyprpaper.conf (confirmed: log always says "no target: no wp will be
# created" regardless of config content) — so set it via IPC instead, once
# the IPC socket is actually up.
set -euo pipefail

WALLPAPER="$HOME/.config/hypr/mocha-wallpaper.jpg"
MONITOR="eDP-1"

for _ in $(seq 1 20); do
    if hyprctl hyprpaper preload "$WALLPAPER" >/dev/null 2>&1; then
        break
    fi
    sleep 0.25
done

hyprctl hyprpaper wallpaper "${MONITOR},${WALLPAPER}"
