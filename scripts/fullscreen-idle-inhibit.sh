#!/usr/bin/env bash
# Blocks hypridle (dpms off / lock / suspend) while any window is fullscreen,
# regardless of whether the app itself requests an idle inhibit.

PID_FILE="/tmp/fullscreen-idle-inhibit.pid"

is_fullscreen() {
    hyprctl activewindow -j 2>/dev/null | jq -e '(.fullscreen // 0) != 0' >/dev/null 2>&1
}

is_inhibiting() {
    [ -f "$PID_FILE" ] && kill -0 "$(cat "$PID_FILE" 2>/dev/null)" 2>/dev/null
}

while true; do
    if is_fullscreen; then
        if ! is_inhibiting; then
            systemd-inhibit --what=idle:sleep \
                --who="hypr-fullscreen-inhibit" \
                --why="Fullscreen window active" \
                --mode=block \
                sleep infinity &
            echo $! > "$PID_FILE"
        fi
    else
        if is_inhibiting; then
            kill "$(cat "$PID_FILE")" 2>/dev/null
            rm -f "$PID_FILE"
        fi
    fi
    sleep 5
done
