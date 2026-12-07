#!/usr/bin/env bash

set -euo pipefail

script_dir="$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)"
HOSTNAME_ENV="${HOSTNAME_ENV:-check-host}"
DEV_ENV="${DEV_ENV:-y}"

# shellcheck source=/dev/null
. "${script_dir}/nix/temporary_xdg.sh"

# shellcheck source=/dev/null
. "${script_dir}/common.sh"
# shellcheck source=/dev/null
. "${REPO_DIR}/scripts/nix/setup.sh"

DISTRO="${CHECK_DISTRO:-$DISTRO}"
case "$DISTRO" in
    Ubuntu) GUI_ENV="${GUI_ENV:-n}" ;;
    *) GUI_ENV="${GUI_ENV:-y}" ;;
esac

if [ "$DISTRO" = "NixOS" ] && { [ "${USE_SYNTHETIC_NIXOS_HARDWARE:-n}" = "y" ] || [ ! -f /etc/nixos/hardware-configuration.nix ]; }; then
    export NIXOS_HARDWARE_CONFIG_OVERRIDE="${REPO_DIR}/scripts/nix/synthetic-hardware-configuration.nix"
fi

pre_setup_nix
flake_ref="path:${NIX_FLAKE_DIR}"
if [ "${SKIP_FLAKE_SHOW:-n}" != "y" ]; then
    nix flake show "$flake_ref"
fi

case "$DISTRO" in
    NixOS)
        configuration_attr="nixosConfigurations.\"${HOSTNAME_ENV}\".config.system.build.toplevel"
        ;;
    Darwin)
        configuration_attr="darwinConfigurations.\"${HOSTNAME_ENV}\".system"
        ;;
    *)
        configuration_attr="homeConfigurations.\"${USER}\".activationPackage"
        ;;
esac

target="${flake_ref}#${configuration_attr}"
if [ -n "${BUILD_OUTPUT_FILE:-}" ]; then
    nix build \
        "$target" \
        --no-link \
        --print-out-paths > "$BUILD_OUTPUT_FILE"
else
    nix eval --raw "${target}.drvPath"
fi
