#!/usr/bin/env bash

validate_hostname() {
    local LC_ALL=C
    if [[ -e /etc/NIXOS ]]; then
        [[ "$1" =~ ^[A-Za-z0-9]([A-Za-z0-9_-]{0,61}[A-Za-z0-9])?$ ]] && return 0
        echo "A NixOS hostname must be 1 to 63 characters, start and end with a letter or digit, and contain only letters, digits, underscores, or hyphens." >&2
    else
        [[ "$1" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] && return 0
        echo "Start the hostname with a letter or digit. Use only letters, digits, dots, underscores, and hyphens." >&2
    fi
    return 1
}

env_settings_file() {
    # shellcheck source=/dev/null
    . "$(dirname -- "${BASH_SOURCE[0]}")/repository.sh" || return 1
    printf '%s\n' "${ENV_FILE:-${REPO_DIR}/results/env_settings}"
}
