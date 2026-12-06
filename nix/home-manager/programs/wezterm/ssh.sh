# shellcheck shell=bash

if [ ! -r "$SSH_EXTRA_CONFIG_FILE" ]; then
  exit 0
fi

ssh_host=$(fzf --reverse --border --ansi --prompt='Server:' < <(ssh-config-hosts "$SSH_EXTRA_CONFIG_FILE")) || {
  status=$?
  case $status in
    1|130) exit 0 ;;
    *) exit "$status" ;;
  esac
}
if [[ -z "$ssh_host" ]]; then
  exit 0
fi

printf '\033]0;%s\033\134' "$ssh_host"
exec ssh -- "$ssh_host"
