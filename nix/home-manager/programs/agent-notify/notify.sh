#!/usr/bin/env sh
set -eu

title=${1:-Agent}
if [ "$#" -gt 0 ]; then
  shift
fi
message=${*:-Hook completed}

host=$(hostname -s 2>/dev/null || hostname 2>/dev/null || printf 'unknown-host')
context="host=${host}"

tmux_display() {
  if [ -n "${TMUX_PANE:-}" ]; then
    set -- -t "$TMUX_PANE" "$@"
  fi
  tmux display-message -p "$@"
}

pane_tty=""
if [ -n "${TMUX:-}" ] && command -v tmux >/dev/null 2>&1; then
  pane_info=$(tmux_display '#{pane_tty}|#S:#I.#P #W' 2>/dev/null || true)
  pane_tty=${pane_info%%|*}
  tmux_context=${pane_info#*|}
  if [ -n "$tmux_context" ]; then
    context="${context} tmux=${tmux_context}"
  fi
fi

context="${context} cwd=${PWD}"
message=$(printf '%s\n%s' "$message" "$context")

build_osc() {
  case ${AGENT_NOTIFY_TRANSPORT:-uservar} in
    osc777)
      printf '\033]777;notify;%s;%s\a' "$1" "$2"
      ;;
    uservar)
      payload=$(printf '%s\n%s' "$1" "$2" | base64) || return
      payload=$(printf '%s' "$payload" | tr -d '\n') || return
      printf '\033]1337;SetUserVar=agent_notify=%s\a' "$payload"
      ;;
    *)
      printf 'notify.sh: unsupported AGENT_NOTIFY_TRANSPORT: %s\n' "$AGENT_NOTIFY_TRANSPORT" >&2
      return 2
      ;;
  esac
}

osc=$(build_osc "$title" "$message")

emit() {
  if [ -n "${TMUX:-}" ]; then
    # The trailing backslash is part of the tmux passthrough terminator.
    # shellcheck disable=SC1003
    printf '\033Ptmux;\033%s\033\\' "$1"
  else
    printf '%s' "$1"
  fi
}

emit_to_tty() (
  emit "$osc" > "$1"
) 2>/dev/null

# Hooks may run with a private PTY or without a controlling terminal.
# Prefer the originating tmux pane over the hook process's /dev/tty.
if [ -w "$pane_tty" ] && emit_to_tty "$pane_tty"; then
  exit 0
fi

# A writable /dev/tty node doesn't guarantee that it can be opened.
if emit_to_tty /dev/tty; then
  exit 0
fi

emit "$osc"
