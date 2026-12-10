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

connection_icon() {
  local interface port
  # Prefer the primary IPv4 interface and fall back to IPv6-only networks.
  interface=$(printf '%s\n' 'show State:/Network/Global/IPv4' 'show State:/Network/Global/IPv6' |
    scutil | awk '$1 == "PrimaryInterface" {print $3; exit}')
  if [[ -z $interface ]]; then
    scutil --nwi | grep -Eq '^[[:space:]]*address[[:space:]]*:[[:space:]]*[^[:space:]]' || return 1
    printf '󰛳\n'
    return 0
  fi
  port=$(networksetup -listallhardwareports | awk -v device="$interface" '
    /^Hardware Port: / {port = substr($0, 16)}
    $1 == "Device:" && $2 == device {print port; exit}
  ')
  case "$port" in
    Wi-Fi|AirPort|*[Ww][Ll][Aa][Nn]*) printf '\n' ;;
    *Ethernet*|*LAN*) printf '󰈀\n' ;;
    *) printf '󰛳\n' ;;
  esac
}

if ! VPN=$(active_vpn_profile); then
	ICON=
	LABEL="VPN ?"
elif [[ $VPN != "" ]]; then
	ICON=
	LABEL=$VPN
elif ICON=$(connection_icon); then
	LABEL=""
else
	ICON=
	LABEL="Not Connected"
fi

sketchybar --set "$NAME" \
	icon="$ICON" \
	label="$LABEL"
