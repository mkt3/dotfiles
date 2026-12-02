#!/usr/bin/env bash

set -euo pipefail

label="$1"
repository="$2"
checkout="$3"

# Only clone when GitHub CLI authentication is already available.
if [[ ! -e "$checkout" && ! -L "$checkout" ]]; then
  if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
    mkdir -p "${checkout%/*}"
    if ! GIT_TERMINAL_PROMPT=0 gh repo clone "$repository" "$checkout"; then
      printf '%s: could not clone %s\n' "$label" "$repository" >&2
    fi
  fi
  exit 0
fi

if [[ ! -e "$checkout/.git" ]]; then
  printf '%s: skipping update because %s is not a Git checkout\n' "$label" "$checkout" >&2
elif ! changes="$(git -C "$checkout" status --porcelain)"; then
  printf '%s: could not check local changes in %s\n' "$label" "$checkout" >&2
elif [[ -n "$changes" ]]; then
  printf '%s: skipping pull because %s has local changes\n' "$label" "$checkout" >&2
elif ! GIT_TERMINAL_PROMPT=0 git -C "$checkout" pull --ff-only; then
  printf '%s: could not update %s\n' "$label" "$checkout" >&2
fi
