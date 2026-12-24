#!/usr/bin/env bash
# Switch the desktop shell for this session: desktop-shell.sh caelestia|waybar
# Login runs "caelestia" (see hypr/hyprland.lua).
set -euo pipefail
run() { setsid -f "$@" >/dev/null 2>&1; }

# Rebuild our copy of the packaged shell and apply caelestia/patches/*.patch.
# ~/.config/quickshell wins over /etc/xdg, so package updates arrive on the next
# start. If a patch no longer fits, start the unmodified shell instead.
sync_shell() {
  local src=/etc/xdg/quickshell/caelestia dst="$HOME/.config/quickshell/caelestia" new p
  new="$dst.new"
  mkdir -p "${dst%/*}"
  rm -rf "$new" "$dst"
  cp -r "$src" "$new"
  for p in "$HOME"/.dotfiles/caelestia/patches/*.patch; do
    if ! patch -s -p1 -d "$new" <"$p" >/dev/null; then
      rm -rf "$new"
      (sleep 5; notify-send "Caelestia" "${p##*/} no longer applies, using the unmodified shell") &
      return
    fi
  done
  mv "$new" "$dst"
}

case "${1:-}" in
  caelestia)
    caelestia shell -k >/dev/null 2>&1 || true
    sync_shell
    for p in waybar swaync hyprpaper; do pkill -x "$p" || true; done
    sleep 0.5
    QS_ICON_THEME=Papirus-Dark caelestia shell -d || true
    sleep 3
    if ! qs -c caelestia ipc call drawers list >/dev/null 2>&1; then
      "$0" waybar
      notify-send "Caelestia" "Did not start, using waybar instead" || true
      exit 1
    fi
    ;;
  waybar)
    caelestia shell -k || true
    sleep 0.5
    run waybar; run swaync; run hyprpaper
    ~/.scripts/set-wallpaper.sh
    ;;
  *) echo "usage: desktop-shell.sh caelestia|waybar" >&2; exit 1 ;;
esac
