#!/usr/bin/env bash

TASK_FILE=@TASK_FILE@
LABEL=$(cat "$TASK_FILE" 2>/dev/null || true)

if [[ $LABEL =~ [^[:space:]] ]]; then
    ICON=""
else
    ICON="󰀦"
    LABEL="No assigned task"
fi

sketchybar --set "$NAME" icon="$ICON" label="$LABEL"
