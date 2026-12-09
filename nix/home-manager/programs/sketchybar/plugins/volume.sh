#!/bin/sh

case "$SENDER" in
  volume_change) volume=$INFO ;;
  forced)
    volume=$(osascript -e 'set settings to get volume settings' \
                       -e 'if output muted of settings then return 0' \
                       -e 'return output volume of settings') || exit 0
    ;;
  *) exit 0 ;;
esac

case "$volume" in
  [6-9][0-9]|100) ICON="󰕾" ;;
  [3-5][0-9]) ICON="󰖀" ;;
  [1-9]|[1-2][0-9]) ICON="󰕿" ;;
  0) ICON="󰖁" ;;
  *) exit 0 ;;
esac

sketchybar --set "$NAME" icon="$ICON" label="$volume%"
