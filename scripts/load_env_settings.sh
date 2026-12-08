#!/usr/bin/env bash

set -euo pipefail

env_settings_error() {
    printf 'Invalid environment settings in %s: %s\n' "$1" "$2" >&2
    return 1
}

load_env_settings() {
    local script_dir env_file line setting_name pending
    local pending_HOSTNAME_ENV pending_DEV_ENV pending_GUI_ENV
    local required_settings=(HOSTNAME_ENV DEV_ENV GUI_ENV)
    script_dir="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || return 1
    # shellcheck source=/dev/null
    . "${script_dir}/env_settings.sh" || return 1

    env_file=$(env_settings_file) || return 1
    if [[ ! -f "$env_file" ]]; then
        env_settings_error "$env_file" "file not found"
        return 1
    fi
    chmod 600 "$env_file" || return 1

    # env_settings_error uses the file path only in its diagnostic.
    # shellcheck disable=SC2094
    while IFS= read -r line || [[ -n "$line" ]]; do
        line=${line%$'\r'}
        case "$line" in
            ""|'#'*) continue ;;
            HOSTNAME_ENV=*|DEV_ENV=*|GUI_ENV=*)
                setting_name=${line%%=*}
                pending=pending_$setting_name
                if [[ -n "${!pending+x}" ]]; then
                    env_settings_error "$env_file" "$setting_name is duplicated"
                    return 1
                fi
                printf -v "$pending" '%s' "${line#*=}"
                ;;
            *)
                env_settings_error "$env_file" "unknown or malformed entry: ${line}"
                return 1
                ;;
        esac
    done < "$env_file" || return 1

    for setting_name in "${required_settings[@]}"; do
        pending=pending_$setting_name
        if [[ -z "${!pending+x}" ]]; then
            env_settings_error "$env_file" "$setting_name is missing"
            return 1
        fi
    done
    if ! is_valid_hostname "$pending_HOSTNAME_ENV"; then
        env_settings_error "$env_file" "HOSTNAME_ENV contains unsupported characters"
        return 1
    fi
    for setting_name in DEV_ENV GUI_ENV; do
        pending=pending_$setting_name
        if [[ "${!pending}" != y && "${!pending}" != n ]]; then
            env_settings_error "$env_file" "$setting_name must be y or n"
            return 1
        fi
    done

    export HOSTNAME_ENV="$pending_HOSTNAME_ENV" DEV_ENV="$pending_DEV_ENV" GUI_ENV="$pending_GUI_ENV"
}

load_env_settings
