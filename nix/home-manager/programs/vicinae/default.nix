{
  cjkSansFont,
  config,
  lib,
  pkgs,
  isDarwin,
  ...
}:
let
  commonSettings = {
    "$schema" = "https://vicinae.com/schemas/config.json";

    keybinding = "emacs";
    close_on_focus_loss = true;
    pop_to_root_on_close = true;
    escape_key_behavior = "close_window";
    consider_preedit = true;
    encrypt_sensitive_data = true;

    telemetry.system_info = false;

    keybinds.toggle-action-panel = "control+T";

    launcher_window.opacity = 0.98;

    font.normal = {
      size = 12;
      family = cjkSansFont;
    };

    theme = {
      light = {
        name = "nord-light";
        icon_theme = "default";
      };
      dark.name = "nord";
    };

    providers = {
      scripts.preferences.customDirs = [ "${wireguardScripts}/bin" ];
      "browser-extension".enabled = false;
      files.enabled = false;
      "raycast-compat".enabled = false;
      theme.enabled = false;
      wm.enabled = false;
      clipboard.preferences = {
        eraseOnStartup = false;
        evictionThreshold = "604800";
        ignorePasswords = true;
        monitoring = true;
        preserveTagged = true;
      };
      power.entrypoints = {
        logout.preferences.confirm = false;
        power-off.preferences.confirm = false;
        reboot.alias = "restart";
        reboot.preferences.confirm = false;
        suspend.preferences.confirm = false;
      };
    };
  };
  wireguardScripts = pkgs.writeShellScriptBin "toggle-wireguard.sh" (''
    # @vicinae.schemaVersion 1
    # @vicinae.title Toggle WireGuard
    # @vicinae.mode silent

    set -euo pipefail
  '' + (if isDarwin then toggleDarwin else toggleLinux));
  toggleDarwin = ''
    wg=/run/current-system/sw/bin/wg-vpn
    profile=$("$wg" list)
    if [[ -z "$profile" || "$profile" == *$'\n'* ]]; then
      echo "Expected exactly one registered wg-vpn profile."
      exit 1
    fi
    interfaces=$("$wg" interfaces)
    while IFS=$'\t' read -r iface name extra; do
      if [[ "$name" == "$profile" && -z "$extra" ]]; then
        exec "$wg" down "$profile"
      fi
    done <<< "$interfaces"
    if [[ -n "$interfaces" ]]; then
      echo "Cannot identify the active WireGuard profile."
      exit 1
    fi
    exec "$wg" up "$profile"
  '';
  toggleLinux = ''
    nmcli=${pkgs.networkmanager}/bin/nmcli
    uuid=$("$nmcli" -t -f UUID,TYPE connection show |
      ${pkgs.gawk}/bin/awk -F: '$2 == "wireguard" { print $1 }')
    if [[ -z "$uuid" || "$uuid" == *$'\n'* ]]; then
      echo "Expected exactly one WireGuard profile in NetworkManager."
      exit 1
    fi
    active=$("$nmcli" -g UUID connection show --active)
    if ${pkgs.gnugrep}/bin/grep -Fxq "$uuid" <<< "$active"; then
      "$nmcli" connection down uuid "$uuid"
    else
      "$nmcli" connection up uuid "$uuid"
    fi
  '';
  platformSettings =
    if isDarwin then {
      providers.clipboard.entrypoints.history.shortcut = "control+Y";
    } else {
      theme.dark.icon_theme = config.gtk.iconTheme.name or "Nordzy-dark";
    };
  settings = lib.recursiveUpdate commonSettings platformSettings;
in
{
  home.packages = lib.mkIf isDarwin [ pkgs.vicinae ];

  # Home Manager's Vicinae module provides the Linux-only systemd integration.
  programs.vicinae = lib.mkIf (!isDarwin) {
    enable = true;
    systemd = {
      enable = true;
      autoStart = true;
    };
    inherit settings;
  };

  # Vicinae is installed as a Nix package on macOS, where the Home Manager
  # module is unavailable. Render the same settings definition directly.
  xdg.configFile."vicinae/settings.json" = lib.mkIf isDarwin {
    text = builtins.toJSON settings;
  };
}
