#!/usr/bin/env bash

active_vpn_profile() {
  local interfaces iface profile extra
  interfaces=$(/run/current-system/sw/bin/wg-vpn interfaces 2>/dev/null) || return 1
  [[ -n $interfaces ]] || return 0

  read -r iface profile extra <<< "$interfaces"
  if [[ $interfaces == *$'\n'* || -n $extra ]]; then
    printf 'VPN\n'
  elif [[ -n $profile ]]; then
    printf '%s\n' "$profile"
  else
    shopt -s nullglob
    ifconfig "$iface" 2>/dev/null | "@PYTHON@" "$(dirname "$0")/match-vpn-profile.py" @WG_CONFIG_DIR@/*.conf
  fi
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
