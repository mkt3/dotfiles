#!/usr/bin/env bash

active_vpn_profile() {
  local interfaces iface names
  interfaces=$(/run/current-system/sw/bin/wg-vpn interfaces 2>/dev/null) || return 1
  [[ -n $interfaces ]] || return 0

  shopt -s nullglob
  while read -r iface names; do
    if [[ -n $names ]]; then
      printf 'profile %s\n' "$names"
    else
      ifconfig "$iface" 2>/dev/null
    fi
  done <<< "$interfaces" | "@PYTHON@" "$(dirname "$0")/match-vpn-profile.py" @WG_CONFIG_DIR@/*.conf
}

if ! VPN=$(active_vpn_profile); then
	ICON=
	LABEL="VPN ?"
elif [[ $VPN != "" ]]; then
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
