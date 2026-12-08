#!/usr/bin/env bash

set -uo pipefail

export PATH="@PATH_PREFIX@:${PATH:-}"

CONFIG_DIR="${XDG_CONFIG_HOME:-${HOME}/.config}/sketchybar"
# shellcheck source=/dev/null
source "$CONFIG_DIR/colors.sh"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=/dev/null
source "$SCRIPT_DIR/state.sh" || exit 1
LOG_FILE=@LOG_FILE@
workspace_prefix="omniwm.workspace."

mkdir -p "$STATE_DIR" || exit 0

# Record demand before waiting. One lock holder consumes all events received
# before its query; events during the query will cause another refresh.
pending="$STATE_DIR/refresh.pending"
touch "$pending" || exit 1
exec 9>>"$STATE_DIR/refresh.flock" || exit 1
/usr/bin/lockf -s 9 || exit 1
[[ -e "$pending" ]] || exit 0
rm -- "$pending" || exit 1

tmp_dir=""
cleanup() {
  if [ -n "$tmp_dir" ]; then
    rm -rf "$tmp_dir"
  fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

debug() {
  if [ "${OMNIWM_SKETCHYBAR_DEBUG:-0}" = "1" ]; then
    printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >>"$LOG_FILE"
  fi
}

for dependency in omniwmctl sketchybar jq; do
  if ! command -v "$dependency" >/dev/null 2>&1; then
    debug "refresh skipped: $dependency is unavailable"
    exit 0
  fi
done

tmp_dir="$(mktemp -d "$STATE_DIR/refresh.XXXXXX")" || exit 1
raw_file="$tmp_dir/query.json"
next_file="$tmp_dir/workspaces.json"

if ! omniwmctl query workspace-bar --json >"$raw_file" 2>/dev/null; then
  debug "refresh skipped: OmniWM IPC query failed"
  exit 0
fi

if ! jq -e -s --arg prefix "$workspace_prefix" -f "$SCRIPT_DIR/workspaces.jq" "$raw_file" >"$next_file" 2>/dev/null; then
  debug "refresh skipped: unexpected workspace-bar JSON"
  exit 0
fi

# Use the running bar as the inventory so a retry can recover from partial updates.
workspace_args=(
  --arg prefix "$workspace_prefix"
  --arg separatorItem "$WORKSPACE_SEPARATOR"
  --slurpfile next "$next_file"
)
if ! sketchybar --query bar >"$tmp_dir/bar.json" 2>>"$LOG_FILE" ||
   ! jq -s -j "${workspace_args[@]}" --arg color "$NORD_POLAR_NIGHT_LIGHT" \
     --arg clickScript "$SCRIPT_DIR/click.sh" -f "$SCRIPT_DIR/workspace-commands.jq" \
     "$tmp_dir/bar.json" >"$tmp_dir/commands" 2>>"$LOG_FILE"; then
  debug "refresh skipped: could not prepare the SketchyBar workspace update"
  exit 1
fi

commands=()
while IFS= read -r -d '' argument; do
  commands+=("$argument")
done <"$tmp_dir/commands"

if ! sketchybar "${commands[@]}" >"$tmp_dir/applied.json" 2>>"$LOG_FILE" ||
   ! jq -e -s "${workspace_args[@]}" \
     -f "$SCRIPT_DIR/verify-workspaces.jq" "$tmp_dir/applied.json" >/dev/null 2>>"$LOG_FILE"; then
  debug "refresh failed: SketchyBar did not apply the workspace update"
  exit 1
fi

mv -f "$next_file" "$STATE_FILE" || exit 1
debug "workspace items refreshed"
