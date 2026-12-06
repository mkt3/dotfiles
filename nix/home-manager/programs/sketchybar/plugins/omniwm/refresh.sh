#!/usr/bin/env bash

set -uo pipefail

export PATH="/etc/profiles/per-user/${USER}/bin:/run/current-system/sw/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:${PATH:-}"

CONFIG_DIR="${XDG_CONFIG_HOME:-${HOME}/.config}/sketchybar"
# shellcheck source=/dev/null
source "$CONFIG_DIR/colors.sh"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=/dev/null
source "$SCRIPT_DIR/state.sh" || exit 1
LOG_FILE="/tmp/sketchybar_omniwm.log"
workspace_prefix="omniwm.workspace."

mkdir -p "$STATE_DIR" || exit 0

# Keep the inode in place and let the OS release the lock when fd 9 closes.
exec 9>>"$STATE_DIR/refresh.flock" || exit 1
/usr/bin/lockf -s -t 0 9 || {
  status=$?
  [ "$status" -eq 75 ] && exit 0
  exit "$status"
}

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

if ! command -v omniwmctl >/dev/null 2>&1 || \
   ! command -v sketchybar >/dev/null 2>&1 || \
   ! command -v jq >/dev/null 2>&1; then
  debug "refresh skipped: omniwmctl, sketchybar, or jq is unavailable"
  exit 0
fi

tmp_dir="$(mktemp -d "$STATE_DIR/refresh.XXXXXX")" || exit 1
raw_file="$tmp_dir/query.json"
next_file="$tmp_dir/workspaces.json"

if ! omniwmctl query workspace-bar --json >"$raw_file" 2>/dev/null; then
  debug "refresh skipped: OmniWM IPC query failed"
  exit 0
fi

if ! jq -e --arg prefix "$workspace_prefix" '
  if .ok == true and .result.kind == "workspace-bar" then
    [
      .result.payload.monitors[]?.workspaces[]?
      | {
          item: ($prefix + (.id | gsub("[^A-Za-z0-9_-]"; "_"))),
          rawName: .rawName,
          displayName: (.displayName // .rawName),
          number: .number,
          isFocused: .isFocused
        }
    ]
  else
    error("unexpected OmniWM response")
  end
' "$raw_file" >"$next_file" 2>/dev/null; then
  debug "refresh skipped: unexpected workspace-bar JSON"
  exit 0
fi

# Use the running bar as the inventory so a retry can recover from partial updates.
if ! sketchybar --query bar >"$tmp_dir/bar.json" 2>>"$LOG_FILE" ||
   ! jq -s -r --arg prefix "$workspace_prefix" --slurpfile next "$next_file" '
     if length == 1 then .[0].items else null end
     | if type != "array" or index("workspace_separator") == null then
         error("workspace separator is unavailable")
       else
         map(select(startswith($prefix))) - [$next[0][].item]
       end
     | .[]
   ' "$tmp_dir/bar.json" >"$tmp_dir/remove" 2>>"$LOG_FILE"; then
  debug "refresh skipped: could not read the SketchyBar item inventory"
  exit 1
fi

jq -j --slurpfile bar "$tmp_dir/bar.json" '
  .[]
  | . as $workspace
  | [
      .item,
      (if $bar[0].items | index($workspace.item) then "existing" else "new" end),
      (.number | tostring),
      .displayName,
      (if .isFocused then "on" else "off" end)
    ][] + "\u0000"
' "$next_file" >"$tmp_dir/items" || exit 1

commands=()
while IFS= read -r item; do
  commands+=(--remove "$item")
done <"$tmp_dir/remove"

while IFS= read -r -d '' item && IFS= read -r -d '' presence &&
      IFS= read -r -d '' number && IFS= read -r -d '' label && IFS= read -r -d '' focused; do
  if [ "$presence" = "new" ]; then
    commands+=(--add item "$item" left)
  fi
  commands+=(--move "$item" before workspace_separator
             --set "$item" background.color="$NORD_POLAR_NIGHT_LIGHT"
                           background.corner_radius=5
                           background.height=20
                           click_script="$SCRIPT_DIR/click.sh"
                           icon="$number" label="$label"
                           background.drawing="$focused"
                           icon.highlight="$focused" label.highlight="$focused")
done <"$tmp_dir/items"

# The query at the end confirms that SketchyBar received the update batch.
commands+=(--query bar)
if ! sketchybar "${commands[@]}" >"$tmp_dir/applied.json" 2>>"$LOG_FILE" ||
   ! jq -e -s --arg prefix "$workspace_prefix" --slurpfile next "$next_file" '
     (if length == 1 then .[0].items else null end) as $items
     | [$next[0][].item] as $expected
     | ($items | index("workspace_separator")) as $separator
     | $separator != null
       and ([$items[] | select(startswith($prefix))] == $expected)
       and ($items[($separator - ($expected | length)):$separator] == $expected)
   ' "$tmp_dir/applied.json" >/dev/null 2>>"$LOG_FILE"; then
  debug "refresh failed: SketchyBar did not apply the workspace update"
  exit 1
fi

mv -f "$next_file" "$STATE_FILE" || exit 1
debug "workspace items refreshed"
