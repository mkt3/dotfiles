#!/usr/bin/env bash

set -u

export PATH="/etc/profiles/per-user/${USER}/bin:/run/current-system/sw/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:${PATH:-}"

# shellcheck source=/dev/null
source "$(dirname "$0")/state.sh" || exit 1

if ! command -v omniwmctl >/dev/null 2>&1 || \
   ! command -v jq >/dev/null 2>&1 || \
   [ ! -r "$STATE_FILE" ] || [ -z "${NAME:-}" ]; then
  exit 0
fi

workspace="$(jq -r --arg item "$NAME" 'first(.[] | select(.item == $item) | .rawName)' "$STATE_FILE" 2>/dev/null)"
[ -n "$workspace" ] || exit 0

# focus-name accepts a raw workspace ID or an unambiguous configured name.
omniwmctl workspace focus-name "$workspace" >/dev/null 2>&1 || true
