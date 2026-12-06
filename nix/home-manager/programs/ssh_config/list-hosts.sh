# shellcheck shell=bash

directive='^[[:space:]]*[Hh][Oo][Ss][Tt]([[:space:]]*=[[:space:]]*|[[:space:]]+)(.*)$'
while IFS= read -r line || [[ -n $line ]]; do
  line=${line%$'\r'}
  [[ $line =~ $directive ]] || continue
  aliases=${BASH_REMATCH[2]%%#*}
  read -r -a hosts <<< "${aliases//,/ }"
  for host in "${hosts[@]}"; do
    case $host in
      \"*\"|\'*\') host=${host:1:${#host}-2} ;;
    esac
    case $host in
      ''|!*|*\**|*\?*) continue ;;
    esac
    printf '%s\n' "$host"
  done
done < "$1"
