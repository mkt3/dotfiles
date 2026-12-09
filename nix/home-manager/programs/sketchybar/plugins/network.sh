#!/usr/bin/env bash

active_vpn_profile() {
  local interfaces profile extra
  interfaces=$(/run/current-system/sw/bin/wg-vpn interfaces 2>/dev/null) || return 1
  [[ -n $interfaces ]] || return 0

  read -r _ profile extra <<< "$interfaces"
  if [[ $interfaces != *$'\n'* && -n $profile && -z $extra ]]; then
    printf '%s\n' "$profile"
  else
    printf 'VPN\n'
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
