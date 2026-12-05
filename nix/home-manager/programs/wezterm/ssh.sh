# shellcheck shell=bash

ssh_config_file="${HOME}/.ssh/extra_config"

if [ ! -r "$ssh_config_file" ]; then
  exit 0
fi

if ! ssh_host=$(fzf --reverse --border --ansi --prompt='Server:' < <(ssh-config-hosts "$ssh_config_file") | cut -d: -f1); then
  exit 0
fi
if [[ -z "$ssh_host" ]]; then
  exit 0
fi

printf '\033]0;%s\033\134' "$ssh_host"
exec ssh -- "$ssh_host"
