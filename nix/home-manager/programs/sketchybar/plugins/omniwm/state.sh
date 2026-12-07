# shellcheck shell=bash
STATE_DIR="/tmp/sketchybar-omniwm-${UID}"
# The workspace scripts source this file and use STATE_FILE in their own shell.
# shellcheck disable=SC2034
STATE_FILE="$STATE_DIR/workspaces.json"
# shellcheck disable=SC2034
WORKSPACE_SEPARATOR="workspace_separator"
# shellcheck disable=SC2034
OMNIWM_REFRESH_EVENT=@REFRESH_EVENT@
