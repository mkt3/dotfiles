# shellcheck shell=bash

declare -A seen=()
directive='^[[:space:]]*[Hh][Oo][Ss][Tt]([[:space:]]*=[[:space:]]*|[[:space:]]+)(.*)$'

print_host_aliases() {
  local line=${1%$'\r'} aliases host
  local -a hosts
  [[ $line =~ $directive ]] || return 0
  aliases=${BASH_REMATCH[2]%%#*}
  read -r -a hosts <<< "$aliases"
  for host in "${hosts[@]}"; do
    case $host in
      \"*\"|\'*\') host=${host:1:${#host}-2} ;;
    esac
    case $host in
      ''|!*|*,*|*\**|*\?*) continue ;;
    esac
    [[ -z ${seen[$host]+x} ]] || continue
    seen["$host"]=1
    printf '%s\n' "$host"
  done
}

for file in "$@"; do
  [[ -r $file ]] || continue
  while IFS= read -r line || [[ -n $line ]]; do
    print_host_aliases "$line"
  done < "$file"
done
