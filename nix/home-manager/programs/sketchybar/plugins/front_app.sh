#!/bin/sh

case "$SENDER" in
  front_app_switched) app=$INFO ;;
  forced)
    app=$(osascript -l JavaScript -e 'ObjC.import("AppKit"); ObjC.unwrap($.NSWorkspace.sharedWorkspace.frontmostApplication.localizedName)') || exit 0
    ;;
  *) exit 0 ;;
esac

[ -n "$app" ] || exit 0
sketchybar --set "$NAME" label="$app"
