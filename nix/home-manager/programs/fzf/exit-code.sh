# shellcheck shell=sh
fzf_exit_code() {
  case $1 in
    1|130) printf '0\n' ;;
    *) printf '%s\n' "$1" ;;
  esac
}
