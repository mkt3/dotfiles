# shellcheck shell=bash

# Start at the end so logging in does not replay old authentication requests.
tail -n 0 -F -- "$HOME/Library/Logs/immurok/immurok.log" |
  while IFS= read -r line; do
    case "$line" in
      *" PAM AUTH sudo: overlay suppressed (caller=manual "*)
        /usr/bin/osascript -e 'display notification "センサーに触れて指紋認証してください。" with title "Immurok · sudo の認証待ち" sound name "Glass"'
        ;;
    esac
  done
