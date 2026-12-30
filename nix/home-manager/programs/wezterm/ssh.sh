# shellcheck shell=bash

if [ ! -r "$SSH_EXTRA_CONFIG_FILE" ]; then
  exit 0
fi

ssh_host=$(fzf --reverse --border --ansi --prompt='Server:' < <(ssh-config-hosts "$SSH_EXTRA_CONFIG_FILE")) || exit "$(fzf_exit_code "$?")"
if [[ -z "$ssh_host" ]]; then
  exit 0
fi

printf '\033]1337;SetUserVar=ssh_host=%s\007' "$(printf %s "$ssh_host" | base64)"
exec ssh -- "$ssh_host"
