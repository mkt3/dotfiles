#!/usr/bin/env bash

set -euo pipefail

env_settings_error() {
    printf 'Invalid environment settings in %s: %s\n' "$1" "$2" >&2
    return 1
}

load_env_settings() {
    local script_dir env_file line setting_name
    script_dir="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
    # shellcheck source=/dev/null
    . "${script_dir}/env_settings.sh"

    env_file=$(env_settings_file)
    local required_settings=(HOSTNAME_ENV DEV_ENV GUI_ENV)
    unset "${required_settings[@]}"

    if [[ ! -f "$env_file" ]]; then
        env_settings_error "$env_file" "file not found"
    fi
    chmod 600 "$env_file"

    # env_settings_error uses the file path only in its diagnostic.
    # shellcheck disable=SC2094
    while IFS= read -r line || [[ -n "$line" ]]; do
        line=${line%$'\r'}
        case "$line" in
            ""|'#'*) continue ;;
            HOSTNAME_ENV=*|DEV_ENV=*|GUI_ENV=*)
                setting_name=${line%%=*}
                [[ -z "${!setting_name+x}" ]] || env_settings_error "$env_file" "$setting_name is duplicated"
                printf -v "$setting_name" '%s' "${line#*=}"
                ;;
            *) env_settings_error "$env_file" "unknown or malformed entry: ${line}" ;;
        esac
    done < "$env_file"

    for setting_name in "${required_settings[@]}"; do
        [[ -n "${!setting_name+x}" ]] || env_settings_error "$env_file" "$setting_name is missing"
    done
    is_valid_hostname "$HOSTNAME_ENV" || env_settings_error "$env_file" "HOSTNAME_ENV contains unsupported characters"
    for setting_name in DEV_ENV GUI_ENV; do
        [[ "${!setting_name}" == y || "${!setting_name}" == n ]] || env_settings_error "$env_file" "$setting_name must be y or n"
    done

    export "${required_settings[@]}"
}

load_env_settings
