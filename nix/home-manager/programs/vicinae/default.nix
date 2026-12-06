{
  cjkSansFont,
  config,
  lib,
  pkgs,
  isDarwin,
  dotfilesPaths,
  ...
}:
let
  settings = {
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
      dark = {
        name = "nord";
      } // lib.optionalAttrs (!isDarwin) {
        icon_theme = config.gtk.iconTheme.name or "Nordzy-dark";
      };
    };

    providers = {
      "browser-extension".enabled = false;
      files.enabled = false;
      "raycast-compat".enabled = false;
      theme.enabled = false;
      wm.enabled = false;
      clipboard = {
        preferences = {
          eraseOnStartup = false;
          evictionThreshold = "604800";
          ignorePasswords = true;
          monitoring = true;
          preserveTagged = true;
        };
      } // lib.optionalAttrs isDarwin {
        entrypoints.history.shortcut = "control+Y";
      };
      power.entrypoints = {
        logout.preferences.confirm = false;
        power-off.preferences.confirm = false;
        reboot.alias = "restart";
        reboot.preferences.confirm = false;
        suspend.preferences.confirm = false;
      };
    } // lib.optionalAttrs isDarwin {
      scripts.preferences.customDirs = [
        "${dotfilesPaths.dataDir}/personal_config/wireguard"
      ];
    };
  };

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
