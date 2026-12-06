#!/usr/bin/env bash

set -euo pipefail

script_dir="$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)"

# shellcheck source=/dev/null
. "${script_dir}/common.sh"

install_macos() (
    if ! developer_dir=$(xcode-select -p 2>/dev/null) || [[ ! -d "$developer_dir" ]]; then
        xcode-select --install
    fi

    if ! command -v brew > /dev/null 2>&1; then
        installer=$(mktemp)
        trap 'rm -f "$installer"' EXIT
        curl -fsSL -o "$installer" https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh
        /bin/bash "$installer"
    fi
)

title "Install/Update essential packages"

mkdir -p "$XDG_CONFIG_HOME"
gnupg_home=${GNUPGHOME:-${HOME}/.gnupg}
mkdir -p "$gnupg_home"
chmod 700 "$gnupg_home"
mkdir -p "${HOME}/.local/bin"

case "$OS" in
    Darwin) install_macos ;;
    Linux) ;;
    *)
        echo "${OS} is not supported."
        exit 1
        ;;
esac
