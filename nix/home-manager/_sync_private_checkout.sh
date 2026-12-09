#!/usr/bin/env bash

set -euo pipefail
export GIT_TERMINAL_PROMPT=0
export GIT_SSH_COMMAND='ssh -o BatchMode=yes'

label="$1"
repository="$2"
checkout="$3"

tracks_expected_repository() (
  local branch remote url
  branch=$(git -C "$checkout" symbolic-ref --quiet HEAD) || return 1
  remote=$(git -C "$checkout" for-each-ref --format='%(upstream:remotename)' "$branch") || return 1
  [[ -n "$remote" && "$remote" != . ]] || return 1
  url=$(git -C "$checkout" remote get-url -- "$remote") || return 1
  url=${url%/}
  url=${url%.git}
  shopt -s nocasematch
  case "$url" in
    "https://github.com/$repository"|"git@github.com:$repository"|"ssh://git@github.com/$repository"|"ssh://git@github.com:22/$repository") return 0 ;;
    *) return 1 ;;
  esac
)

# Only clone when GitHub CLI authentication is already available.
if [[ ! -e "$checkout" && ! -L "$checkout" ]]; then
  if command -v gh >/dev/null 2>&1 && gh auth status --hostname github.com --active >/dev/null 2>&1; then
    mkdir -p "${checkout%/*}"
    if ! GH_HOST=github.com gh repo clone "$repository" "$checkout"; then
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
elif ! tracks_expected_repository; then
  printf '%s: skipping pull because the current branch does not track github.com/%s\n' "$label" "$repository" >&2
elif ! git -C "$checkout" pull --ff-only; then
  printf '%s: could not update %s\n' "$label" "$checkout" >&2
fi
