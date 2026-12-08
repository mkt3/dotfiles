#!/usr/bin/env bash

active_vpn_profile() {
  local wg_bin="@WG_BIN@" iface
  local -a configs interfaces
  if [[ ! -x "$wg_bin" ]]; then
    wg_bin=$(command -v wg) || return 0
  fi

  read -r -a interfaces < <(sudo -n "$wg_bin" show interfaces 2>/dev/null)
  (( ${#interfaces[@]} )) || return 0

  shopt -s nullglob
  configs=(@WG_CONFIG_DIR@/*.conf)
  if (( ${#configs[@]} == 0 )); then
    echo VPN
    return
  fi
  for iface in "${interfaces[@]}"; do
    ifconfig "$iface" 2>/dev/null
  done | "@PYTHON@" "$(dirname "$0")/match-vpn-profile.py" "${configs[@]}"
}

VPN=$(active_vpn_profile)
if [[ $VPN != "" ]]; then
	ICON=
	LABEL=$VPN
elif scutil --nwi | grep -Eq '^[[:space:]]*address[[:space:]]*:[[:space:]]*[^[:space:]]'; then
	ICON=
	LABEL=""
else
	ICON=
	LABEL="Not Connected"
fi

sketchybar --set "$NAME" \
	icon="$ICON" \
	label="$LABEL"
