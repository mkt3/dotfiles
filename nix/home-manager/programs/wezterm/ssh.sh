# shellcheck shell=bash

ssh_config_file="${HOME}/.ssh/extra_config"

if [ ! -r "$ssh_config_file" ]; then
  exit 0
fi

list_hosts() {
  local line aliases host
  local -a hosts
  local directive='^[[:space:]]*[Hh][Oo][Ss][Tt]([[:space:]]*=[[:space:]]*|[[:space:]]+)(.*)$'
  while IFS= read -r line || [[ -n $line ]]; do
    [[ $line =~ $directive ]] || continue
    aliases=${BASH_REMATCH[2]%%#*}
    read -r -a hosts <<< "${aliases//,/ }"
    for host in "${hosts[@]}"; do
      case $host in
        !*|*\**|*\?*) continue ;;
      esac
      printf '%s\n' "$host"
    done
  done < "$ssh_config_file"
}

if ! ssh_host=$(fzf --reverse --border --ansi --prompt='Server:' < <(list_hosts) | cut -d: -f1); then
  exit 0
fi
if [[ -z "$ssh_host" ]]; then
  exit 0
fi

printf '\033]0;%s\033\134' "$ssh_host"
exec ssh -- "$ssh_host"
