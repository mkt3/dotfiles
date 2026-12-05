#!/bin/sh

battery_status=$(pmset -g batt) || exit 0
percentage=$(printf '%s\n' "$battery_status" | awk 'match($0, /[0-9]+%/) { print substr($0, RSTART, RLENGTH - 1); exit }')

if [ -z "$percentage" ]; then
  exit 0
fi

case "$battery_status" in
  *"AC Power"*) icon="" ;;
  *)
    case "$percentage" in
      9[0-9]|100) icon="" ;;
      [6-8][0-9]) icon="" ;;
      [3-5][0-9]) icon="" ;;
      [1-2][0-9]) icon="" ;;
      *) icon="" ;;
    esac
    ;;
esac

sketchybar --set "$NAME" icon="$icon" label="$percentage%"
