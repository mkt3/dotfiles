#!/usr/bin/env bash

set -euo pipefail

if [ "$#" -eq 0 ]; then
    echo "Usage: with_lock.sh command [args...]" >&2
    exit 2
fi

lock_root="${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}"
lock_file="${lock_root}/mkt3-dotfiles-${UID:-$(id -u)}.flock"
lock_conflict_status=75

case "$(uname -s)" in
    Darwin) lock_command=(/usr/bin/lockf -s -t 0) ;;
    Linux) lock_command=(flock -n -E "$lock_conflict_status") ;;
    *)
        echo "Unsupported OS for the dotfiles lock." >&2
        exit 1
        ;;
esac

# Keep the file in place so all invocations lock the same inode.
# Hold the lock in this wrapper until the foreground command finishes.
exec 9>>"$lock_file"
if "${lock_command[@]}" 9; then
    (exec -- "$@" 9>&-)
else
    status=$?
    if [ "$status" -eq "$lock_conflict_status" ]; then
        echo "Another dotfiles operation is already running." >&2
        exit 1
    fi
    printf 'Unable to acquire dotfiles lock: %s\n' "$lock_file" >&2
    exit "$status"
fi
