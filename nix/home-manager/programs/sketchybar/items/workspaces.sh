#!/usr/bin/env bash

# shellcheck source=/dev/null
source "$PLUGIN_DIR/omniwm/state.sh" || return 1

# The hidden observer turns OmniWM IPC notifications into targeted item
# updates; reloading the whole bar is never necessary.
sketchybar --add event omniwm_refresh                              \
           --add item omniwm.observer left                        \
           --set omniwm.observer drawing=off                      \
                                  script="$PLUGIN_DIR/omniwm/refresh.sh" \
           --subscribe omniwm.observer omniwm_refresh

# Invalidate the click map and request a refresh after installing the observer.
# The launchd watcher also requests an initial event on connect.
rm -f "$STATE_FILE"
sketchybar --trigger omniwm_refresh
