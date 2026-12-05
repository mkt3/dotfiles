#!/usr/bin/env bash

set -euo pipefail

script_dir="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
repo_dir="${REPO_DIR:-$(CDPATH='' cd -- "${script_dir}/.." && pwd)}"
env_file="${ENV_FILE:-${repo_dir}/results/env_settings}"
# shellcheck source=/dev/null
. "${script_dir}/setup_env.sh"

unset HOSTNAME_ENV DEV_ENV GUI_ENV

fail() {
    printf 'Invalid environment settings in %s: %s\n' "$env_file" "$1" >&2
    return 1
}

if [[ ! -f "$env_file" ]]; then
    fail "file not found"
fi
chmod 600 "$env_file"

while IFS= read -r line || [[ -n "$line" ]]; do
    case "$line" in
        ""|'#'*) continue ;;
        HOSTNAME_ENV=*|DEV_ENV=*|GUI_ENV=*)
            setting_name=${line%%=*}
            [[ -z "${!setting_name+x}" ]] || fail "$setting_name is duplicated"
            printf -v "$setting_name" '%s' "${line#*=}"
            ;;
        *) fail "unknown or malformed entry: ${line}" ;;
    esac
done < "$env_file"

[[ -n "${HOSTNAME_ENV+x}" ]] || fail "HOSTNAME_ENV is missing"
[[ -n "${DEV_ENV+x}" ]] || fail "DEV_ENV is missing"
[[ -n "${GUI_ENV+x}" ]] || fail "GUI_ENV is missing"
is_valid_hostname "$HOSTNAME_ENV" || fail "HOSTNAME_ENV contains unsupported characters"
[[ "$DEV_ENV" == y || "$DEV_ENV" == n ]] || fail "DEV_ENV must be y or n"
[[ "$GUI_ENV" == y || "$GUI_ENV" == n ]] || fail "GUI_ENV must be y or n"

export HOSTNAME_ENV DEV_ENV GUI_ENV
