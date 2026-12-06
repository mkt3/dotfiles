#!/usr/bin/env bash

is_valid_hostname() {
    [[ "$1" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]
}

env_settings_file() {
    # shellcheck source=/dev/null
    . "$(dirname -- "${BASH_SOURCE[0]}")/repository.sh" || return 1
    printf '%s\n' "${ENV_FILE:-${REPO_DIR}/results/env_settings}"
}

if [[ "${BASH_SOURCE[0]}" != "$0" ]]; then
    return 0
fi

set -euo pipefail

env_file=$(env_settings_file)
host_name=""
is_dev=""
is_gui=""

umask 077
mkdir -p -- "$(dirname -- "$env_file")"

read_answer() {
    local question="$1"
    if ! read -r -p "$question: " "$2"; then
        printf 'Input ended while waiting for an answer to: %s\n' "$question" >&2
        return 1
    fi
}

ask_yes_no() {
    local prompt="$1"
    local result_var="$2"
    local answer

    while true; do
        read_answer "$prompt (y/n)" answer
        case "$answer" in
            [Yy]|[Yy][Ee][Ss]) printf -v "$result_var" '%s' "y"; break;;
            [Nn]|[Nn][Oo]) printf -v "$result_var" '%s' "n"; break;;
            * ) echo "Please answer y or n.";;
        esac
    done
}

ask_hostname() {
    local default_host_name=""
    local prompt="What's the unique hostname for this system configuration"

    default_host_name="$(hostname -s 2>/dev/null || true)"
    if is_valid_hostname "$default_host_name"; then
        prompt+=" [$default_host_name]"
    else
        default_host_name=""
    fi

    while true; do
        read_answer "$prompt" host_name
        host_name="${host_name:-$default_host_name}"
        if is_valid_hostname "$host_name"; then
            break
        fi
        echo "Start the hostname with a letter or number. Use only letters, numbers, dots, underscores, and hyphens."
    done
}


echo "--- Environment Setup Wizard ---"

ask_hostname

ask_yes_no "Is this a development environment? (Installs coding/tooling packages)" is_dev
ask_yes_no "Is this a GUI environment? (Installs desktop/window manager packages)" is_gui

echo "Saving environment variables to $env_file"

tmp_file=$(mktemp "${env_file}.XXXXXX")
trap 'rm -f -- "$tmp_file"' EXIT
{
    echo "HOSTNAME_ENV=${host_name}"
    echo "DEV_ENV=${is_dev}"
    echo "GUI_ENV=${is_gui}"
} > "$tmp_file"
mv -f -- "$tmp_file" "$env_file"

echo "Setup complete."
