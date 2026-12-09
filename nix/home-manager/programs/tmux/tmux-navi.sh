# shellcheck shell=bash

pane=$(tmux display-message -p '#{pane_id}')
export FZF_DEFAULT_OPTS="${FZF_DEFAULT_OPTS:+$FZF_DEFAULT_OPTS }-m"

snippet=$(navi --print)
if [[ -z "$snippet" ]]; then
  exit 0
fi

buffer="navi-$$"
if ! printf '%s' "$snippet" | tmux load-buffer -b "$buffer" - \; paste-buffer -drp -t "$pane" -b "$buffer"; then
  tmux delete-buffer -b "$buffer" 2>/dev/null || true
  exit 1
fi
