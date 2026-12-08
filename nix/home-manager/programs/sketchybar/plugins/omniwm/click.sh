#!/usr/bin/env bash

set -u

export PATH="@PATH_PREFIX@:${PATH:-}"

# shellcheck source=/dev/null
source "$(dirname "$0")/state.sh" || exit 1

if ! command -v omniwmctl >/dev/null 2>&1 || \
   ! command -v jq >/dev/null 2>&1 || \
   [ ! -r "$STATE_FILE" ] || [ -z "${NAME:-}" ]; then
  exit 0
fi

# The bar item's .id is a UUID. focus-name uses the raw workspace ID in .rawName.
workspace="$(jq -er --arg item "$NAME" 'first(.[] | select(.item == $item) | .rawName)' "$STATE_FILE" 2>/dev/null)" || exit 0
[ -n "$workspace" ] || exit 0

omniwmctl workspace focus-name "$workspace" >/dev/null 2>&1 || true
