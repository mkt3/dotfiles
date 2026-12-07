#!/usr/bin/env bash

is_valid_hostname() {
    [[ "$1" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]
}

env_settings_file() {
    # shellcheck source=/dev/null
    . "$(dirname -- "${BASH_SOURCE[0]}")/repository.sh" || return 1
    printf '%s\n' "${ENV_FILE:-${REPO_DIR}/results/env_settings}"
}
