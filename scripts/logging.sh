#!/usr/bin/env bash

print_log_line() {
    local color=$1 text=$2 suffix=${3-}
    if [[ -t 1 ]]; then
        printf '\033[%sm%s\033[0m%s\n' "$color" "$text" "$suffix"
    else
        printf '%s%s\n' "$text" "$suffix"
    fi
}

title() {
    printf '\n'
    print_log_line '1;38;5;243' '============================================='
    print_log_line '1;35' "$1"
    print_log_line '1;38;5;243' '---------------------------------------------'
}

error() {
    print_log_line '1;31' 'Error: ' "$1" >&2
    exit 1
}

warning() {
    print_log_line '1;33' 'Warning: ' "$1" >&2
}

info() {
    print_log_line '1;34' 'Info: ' "$1"
}

success() {
    print_log_line '1;32' "$1"
}
