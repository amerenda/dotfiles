#!/usr/bin/env bash
# Adaptive backlight stepping: bigger steps near 100%, smaller steps near 0%.
#
# acpi_video0 only exposes 19 raw hardware levels (~5.3% each), so hardware
# steps happen in raw units, tiered by current level. Below the hardware
# floor (raw 1, ~5.3%) we hand off to wl-gammarelay-rs, a Wayland gamma
# daemon that can dim the rendered image continuously, to reach as low as 1%
# without ever cutting the backlight fully off.
set -euo pipefail

direction="${1:?usage: brightness-step.sh up|down}"
device="acpi_video0"
gamma_dest="rs.wl-gammarelay"
gamma_iface="rs.wl.gammarelay"

hw_min=1
hw_floor_pct=$(( 100 * hw_min / $(brightnessctl -d "$device" m) ))  # ~5%
sw_min_pct=1
sw_step_pct=1

get_sw() {
  busctl --user get-property "$gamma_dest" / "$gamma_iface" Brightness 2>/dev/null \
    | awk '{print $2}'
}
set_sw() {
  busctl --user set-property "$gamma_dest" / "$gamma_iface" Brightness d "$1" >/dev/null
}

current=$(brightnessctl -d "$device" g)
max=$(brightnessctl -d "$device" m)
sw=$(get_sw || echo 1)
sw=${sw:-1}

if [[ "$direction" == "down" ]]; then
  if (( current > hw_min )); then
    pct=$(( current * 100 / max ))
    if   (( pct >= 60 )); then step=3
    elif (( pct >= 25 )); then step=2
    else step=1
    fi
    new=$(( current - step ))
    (( new < hw_min )) && new=$hw_min
    brightnessctl -d "$device" set "$new" >/dev/null
  else
    # already at hardware floor (~5%): dim further in software, down to 1%
    eff_pct=$(awk -v h="$hw_floor_pct" -v s="$sw" 'BEGIN{printf "%.0f", h*s}')
    new_eff=$(( eff_pct - sw_step_pct ))
    (( new_eff < sw_min_pct )) && new_eff=$sw_min_pct
    new_sw=$(awk -v e="$new_eff" -v h="$hw_floor_pct" 'BEGIN{printf "%.4f", e/h}')
    set_sw "$new_sw"
  fi
else
  if awk -v s="$sw" 'BEGIN{exit !(s < 0.999)}'; then
    # currently software-dimmed below the hardware floor: brighten back toward it
    eff_pct=$(awk -v h="$hw_floor_pct" -v s="$sw" 'BEGIN{printf "%.0f", h*s}')
    new_eff=$(( eff_pct + sw_step_pct ))
    (( new_eff > hw_floor_pct )) && new_eff=$hw_floor_pct
    new_sw=$(awk -v e="$new_eff" -v h="$hw_floor_pct" 'BEGIN{printf "%.4f", e/h}')
    set_sw "$new_sw"
  else
    pct=$(( current * 100 / max ))
    if   (( pct >= 60 )); then step=3
    elif (( pct >= 25 )); then step=2
    else step=1
    fi
    new=$(( current + step ))
    (( new > max )) && new=$max
    brightnessctl -d "$device" set "$new" >/dev/null
  fi
fi
