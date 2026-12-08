{
  config,
  dotfilesPaths,
  lib,
  orgClockChangeEvent,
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
  omniwmRefreshEvent = "omniwm_refresh";
  omniwmPathPrefix = "/etc/profiles/per-user/$USER/bin:/run/current-system/sw/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin";
  pluginReplacements = {
    "omniwm/click.sh".PATH_PREFIX = omniwmPathPrefix;
    "omniwm/state.sh".REFRESH_EVENT = lib.escapeShellArg omniwmRefreshEvent;
    "omniwm/refresh.sh" = {
      PATH_PREFIX = omniwmPathPrefix;
      LOG_FILE = lib.escapeShellArg omniwmLogFile;
    };
    "network.sh" = {
      PYTHON = lib.getExe pkgs.python3;
      # sudoers matches this profile path.
      WG_BIN = (import ../../../wireguard-paths.nix config.home.username).wg;
      WG_CONFIG_DIR = lib.escapeShellArg "${config.xdg.configHome}/wg";
    };
    "org-task.sh".TASK_FILE = lib.escapeShellArg dotfilesPaths.orgClockTaskFile;
  };
  installPlugin = path: replacements: ''
    install -m755 ${pkgs.replaceVars (./plugins + "/${path}") replacements} "$out/plugins/${path}"
  '';
  taskReminder = import ../../../build-swift-binary.nix {
    inherit pkgs;
    name = "org-task-reminder";
    src = ./task-reminder.swift;
  };
  configDirectory = pkgs.runCommandLocal "sketchybar-config" { } ''
    mkdir -p "$out/plugins"
    install -m755 ${
      pkgs.replaceVars ./sketchybarrc {
        ORG_CLOCK_CHANGE_EVENT = lib.escapeShellArg orgClockChangeEvent;
      }
    } "$out/sketchybarrc"
    install -m755 ${colors} "$out/colors.sh"
    cp -R ${./items} "$out/items"
    cp -R ${./plugins}/. "$out/plugins/"
    chmod u+w "$out/plugins" "$out/plugins/omniwm"
    ${lib.concatStrings (lib.mapAttrsToList installPlugin pluginReplacements)}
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
        dotfilesPaths.orgClockTaskFile
      ];
      KeepAlive = true;
      LimitLoadToSessionType = "Aqua";
    };
  };

  launchd.agents.sketchybar-clock = {
    enable = true;
    config = {
      ProgramArguments = [
        (lib.getExe config.programs.sketchybar.finalPackage)
        "--trigger"
        "clock_minute"
      ];
      # Unspecified calendar fields are wildcards, so this fires every minute.
      StartCalendarInterval = [ { } ];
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
        omniwmRefreshEvent
      ];
      RunAtLoad = true;
      KeepAlive = true;
      ThrottleInterval = 5;
      StandardOutPath = omniwmLogFile;
      StandardErrorPath = omniwmLogFile;
    };
  };
}
