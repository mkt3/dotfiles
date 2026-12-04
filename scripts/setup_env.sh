#!/usr/bin/env bash

is_valid_hostname() {
    [[ "$1" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]
}

if [[ "${BASH_SOURCE[0]}" != "$0" ]]; then
    return 0
fi

set -euo pipefail

script_dir="$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)"
repo_dir="$(CDPATH='' cd -- "${script_dir}/.." && pwd)"
ENV_FILE="${ENV_FILE:-${repo_dir}/results/env_settings}"
host_name=""
is_dev=""
is_gui=""

umask 077

ask_yes_no() {
    local prompt="$1"
    local result_var="$2"
    local answer

    while true; do
        read -r -p "$prompt (y/n): " answer
        case "$answer" in
            [Yy]* ) printf -v "$result_var" '%s' "y"; break;;
            [Nn]* ) printf -v "$result_var" '%s' "n"; break;;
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
        read -r -p "$prompt: " host_name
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

echo "Saving environment variables to $ENV_FILE"

tmp_file=$(mktemp "${ENV_FILE}.XXXXXX")
trap 'rm -f -- "$tmp_file"' EXIT
{
    echo "HOSTNAME_ENV=${host_name}"
    echo "DEV_ENV=${is_dev}"
    echo "GUI_ENV=${is_gui}"
} > "$tmp_file"
mv -f -- "$tmp_file" "$ENV_FILE"

echo "Setup complete."
