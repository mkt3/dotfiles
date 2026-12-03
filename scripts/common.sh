#!/usr/bin/env bash

set -euo pipefail

common_script_dir="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
. "${common_script_dir}/repository.sh"
# shellcheck source=/dev/null
. "${common_script_dir}/logging.sh"

# shellcheck disable=SC2034
NIX_CMD=(nix)

# XDG Base Directory Specification
XDG_CONFIG_HOME=${XDG_CONFIG_HOME:-${HOME}/.config}

# GnuPG Home
GNUPGHOME=${GNUPGHOME:-${HOME}/.gnupg}

# shellcheck source=/dev/null
. "${REPO_DIR}/nix/home-manager/programs/zsh/env.sh"
