#!/usr/bin/env bash

active_vpn_profile() {
  local wg_bin="@WG_BIN@" iface
  local -a configs interfaces
  if [[ ! -x "$wg_bin" ]]; then
    wg_bin=$(command -v wg) || return 0
  fi

  shopt -s nullglob
  configs=(@WG_CONFIG_DIR@/*.conf)
  (( ${#configs[@]} )) || return 0
  read -r -a interfaces < <(sudo -n "$wg_bin" show interfaces 2>/dev/null)
  (( ${#interfaces[@]} )) || return 0

  for iface in "${interfaces[@]}"; do
    ifconfig "$iface" 2>/dev/null
  done | awk -f "$(dirname "$0")/match-vpn-profile.awk" - "${configs[@]}"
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
