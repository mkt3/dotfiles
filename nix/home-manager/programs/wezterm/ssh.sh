# shellcheck shell=bash

if [ ! -r "$SSH_EXTRA_CONFIG_FILE" ]; then
  exit 0
fi

if ! ssh_host=$(fzf --reverse --border --ansi --prompt='Server:' < <(ssh-config-hosts "$SSH_EXTRA_CONFIG_FILE")); then
  exit 0
fi
if [[ -z "$ssh_host" ]]; then
  exit 0
fi

printf '\033]0;%s\033\134' "$ssh_host"
exec ssh -- "$ssh_host"
