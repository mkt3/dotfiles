{
  config,
  dotfilesPaths,
  lib,
  pkgs,
  ...
}:
let
  nord = import ../nord/palette.nix;
  argb = color: "0xff${lib.removePrefix "#" color}";
  colors = pkgs.writeText "sketchybar-colors.sh" ''
    #!/usr/bin/env sh
    NORD_POLAR_NIGHT=${argb nord.surface}
    NORD_POLAR_NIGHT_LIGHT=${argb nord.muted}
    NORD_SNOW_STORM_MUTED=${argb nord.text}
    NORD_SNOW_STORM=${argb nord.textBright}
    NORD_FROST=${argb nord.accent}
  '';
  omniwmLogFile = "${config.home.homeDirectory}/Library/Logs/sketchybar-omniwm.log";
  refreshPlugin = pkgs.replaceVars ./plugins/omniwm/refresh.sh {
    LOG_FILE = lib.escapeShellArg omniwmLogFile;
  };
  networkPlugin = pkgs.replaceVars ./plugins/network.sh {
    # sudoers matches this profile path.
    WG_BIN = (import ../../../wireguard-paths.nix config.home.username).wg;
    WG_CONFIG_DIR = lib.escapeShellArg "${config.xdg.configHome}/wg";
  };
  taskFile = "${config.xdg.stateHome}/emacs/${dotfilesPaths.orgClockTaskFileName}";
  taskPlugin = pkgs.replaceVars ./plugins/org-task.sh {
    TASK_FILE = lib.escapeShellArg taskFile;
  };
  taskReminder = import ../../../build-swift-binary.nix {
    inherit pkgs;
    name = "org-task-reminder";
    src = ./task-reminder.swift;
  };
  configDirectory = pkgs.runCommandLocal "sketchybar-config" { } ''
    mkdir -p "$out/plugins"
    install -m755 ${./sketchybarrc} "$out/sketchybarrc"
    install -m755 ${colors} "$out/colors.sh"
    cp -R ${./items} "$out/items"
    cp -R ${./plugins}/. "$out/plugins/"
    chmod u+w "$out/plugins" "$out/plugins/omniwm"
    install -m755 ${refreshPlugin} "$out/plugins/omniwm/refresh.sh"
    install -m755 ${networkPlugin} "$out/plugins/network.sh"
    install -m755 ${taskPlugin} "$out/plugins/org-task.sh"
  '';
in
{
  programs.sketchybar = {
    enable = true;
    config = {
      source = configDirectory;
      recursive = true;
    };
    extraPackages = with pkgs; [
      coreutils
      gnugrep
      wireguard-tools
    ];
  };

  launchd.agents.org-task-reminder = {
    enable = true;
    config = {
      ProgramArguments = [
        (lib.getExe taskReminder)
        taskFile
      ];
      KeepAlive = true;
      LimitLoadToSessionType = "Aqua";
    };
  };

  launchd.agents.sketchybar-omniwm-watch = {
    enable = true;
    config = {
      ProgramArguments = [
        (lib.getExe' config.lib.omniwm.package "omniwmctl")
        "watch"
        "workspace-bar"
        "--reconnect"
        "--exec"
        (lib.getExe config.programs.sketchybar.finalPackage)
        "--trigger"
        "omniwm_refresh"
      ];
      RunAtLoad = true;
      KeepAlive = true;
      ThrottleInterval = 5;
      StandardOutPath = omniwmLogFile;
      StandardErrorPath = omniwmLogFile;
    };
  };
}
