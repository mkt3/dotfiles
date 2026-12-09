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

configuration_attr_for() {
    case "$1" in
        NixOS) printf 'nixosConfigurations."%s".config.system.build.toplevel\n' "$HOSTNAME_ENV" ;;
        Darwin) printf 'darwinConfigurations."%s".system\n' "$HOSTNAME_ENV" ;;
        Ubuntu) printf 'homeConfigurations."%s".activationPackage\n' "$USER" ;;
    esac
}

DISTRO="${CHECK_DISTRO:-$DISTRO}"
case "$DISTRO" in
    Ubuntu) GUI_ENV="${GUI_ENV:-n}" ;;
    *) GUI_ENV="${GUI_ENV:-y}" ;;
esac

if [ "$DISTRO" = "NixOS" ]; then
    if [[ ${USE_SYNTHETIC_NIXOS_HARDWARE:-n} == y ||
          ( -z ${NIXOS_HARDWARE_CONFIG_OVERRIDE:-} && ! -f $DEFAULT_NIXOS_HARDWARE_CONFIG ) ]]; then
        use_synthetic_nixos_hardware
    fi
fi

pre_setup_nix
flake_ref="path:${NIX_FLAKE_DIR}"
if [ "${SKIP_FLAKE_SHOW:-n}" != "y" ]; then
    nix flake show "$flake_ref"
fi

target="${flake_ref}#$(configuration_attr_for "$DISTRO")"
if [ -n "${BUILD_OUTPUT_FILE:-}" ]; then
    nix build \
        "$target" \
        --no-link \
        --print-out-paths > "$BUILD_OUTPUT_FILE"
else
    nix eval --raw "${target}.drvPath"
fi
