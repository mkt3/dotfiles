#!/usr/bin/env bash

# The hidden observer turns OmniWM IPC notifications into targeted item
# updates; reloading the whole bar is never necessary.
sketchybar --add event "$OMNIWM_REFRESH_EVENT"                     \
           --add item omniwm.observer left                        \
           --set omniwm.observer drawing=off                      \
                                  script="$PLUGIN_DIR/omniwm/refresh.sh" \
           --subscribe omniwm.observer "$OMNIWM_REFRESH_EVENT"

# Invalidate the click map and request a refresh after installing the observer.
# The launchd watcher also requests an initial event on connect.
rm -f "$STATE_FILE"
sketchybar --trigger "$OMNIWM_REFRESH_EVENT"
