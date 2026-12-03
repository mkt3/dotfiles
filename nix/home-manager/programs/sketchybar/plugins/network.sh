#!/usr/bin/env bash

IP_ADDRESS=$(scutil --nwi | grep address | sed 's/.*://' | tr -d ' ' | head -1)
VPN=""

WG_BIN="@WG_BIN@"
if [ ! -x "$WG_BIN" ]; then
  WG_BIN=$(command -v wg || true)
fi

shopt -s nullglob
configs=("${HOME}/.config/wg/"*.conf)
if [[ -n "$WG_BIN" && ${#configs[@]} -gt 0 ]]; then
  read -r -a interfaces < <(sudo -n "$WG_BIN" show interfaces 2>/dev/null)
  if (( ${#interfaces[@]} )); then
    VPN=$(
      for iface in "${interfaces[@]}"; do
        ifconfig "$iface" 2>/dev/null
      done | awk '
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
      ' - "${configs[@]}"
    )
  fi
fi

if [[ $VPN != "" ]]; then
	ICON=
	LABEL=$VPN
elif [[ $IP_ADDRESS != "" ]]; then
	ICON=
	LABEL=""
else
	ICON=
	LABEL="Not Connected"
fi

sketchybar --set "$NAME" \
	icon="$ICON" \
	label="$LABEL"
