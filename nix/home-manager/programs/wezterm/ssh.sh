#!/usr/bin/env bash

set -euo pipefail

ssh_config_file="${HOME}/.ssh/extra_config"
host_list=""

if [ ! -r "$ssh_config_file" ]; then
  exit 0
fi

while IFS= read -r line; do
  if [[ $line =~ ^Host ]] && [[ ! $line =~ \* ]]; then
    hosts="${line#Host }"
    hosts="${hosts//,/ }"
    for host in $hosts; do
      host_list+="${host}\n"
    done
  fi
done < "$ssh_config_file"

if ! ssh_host=$(echo -e "$host_list" | fzf --reverse --border --ansi --prompt='Server:' | cut -d: -f1); then
  exit 0
fi
if [[ -z "$ssh_host" ]]; then
  exit 0
fi

printf '\033]0;%s\033\134' "$ssh_host"
exec ssh -- "$ssh_host"
