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
  done | match_vpn_profile "${configs[@]}"
}

match_vpn_profile() {
  awk '
    FILENAME == "-" {
      if ($1 == "inet" || $1 == "inet6") {
        sub(/%.*/, "", $2)
        active[tolower($2)] = 1
      }
      next
    }
    /^[[:space:]]*Address[[:space:]]*=/ {
      sub(/^[^=]*=/, "")
      sub(/#.*/, "")
      count = split($0, addresses, ",")
      for (i = 1; i <= count; i++) {
        addr = addresses[i]
        gsub(/[[:space:]]/, "", addr)
        sub(/\/.*/, "", addr)
        if (tolower(addr) in active) profile = FILENAME
      }
    }
    END {
      sub(/^.*\//, "", profile)
      sub(/\.conf$/, "", profile)
      print profile
    }
  ' - "$@"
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
