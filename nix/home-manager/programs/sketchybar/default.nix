{
  config,
  dotfilesPaths,
  lib,
  pkgs,
  ...
}:
let
  omniwm = pkgs.callPackage ../../packages/omniwm { };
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
  networkPlugin = pkgs.replaceVars ./plugins/network.sh {
    # sudoers matches this profile path.
    WG_BIN = "/etc/profiles/per-user/${config.home.username}/bin/wg";
  };
  taskFile = "${config.xdg.stateHome}/emacs/${dotfilesPaths.orgClockTaskFileName}";
  taskPlugin = pkgs.replaceVars ./plugins/org-task.sh {
    TASK_FILE = lib.escapeShellArg taskFile;
  };
  taskReminder = pkgs.runCommand "org-task-reminder" { nativeBuildInputs = [ pkgs.swift ]; } ''
    mkdir -p "$out/bin"
    swiftc -O -module-cache-path "$TMPDIR/swift-cache" ${./task-reminder.swift} -o "$out/bin/org-task-reminder"
  '';
  configDirectory = pkgs.runCommandLocal "sketchybar-config" { } ''
    mkdir -p "$out/plugins"
    install -m755 ${./sketchybarrc} "$out/sketchybarrc"
    install -m755 ${colors} "$out/colors.sh"
    cp -R ${./items} "$out/items"
    cp -R ${./plugins}/. "$out/plugins/"
    chmod u+w "$out/plugins"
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
      gnused
      wireguard-tools
    ];
  };

  launchd.agents.org-task-reminder = {
    enable = true;
    config = {
      ProgramArguments = [
        "${taskReminder}/bin/org-task-reminder"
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
        (lib.getExe' omniwm "omniwmctl")
        "watch"
        "workspace-bar"
        "--reconnect"
        "--exec"
        (lib.getExe config.programs.sketchybar.finalPackage)
        "--trigger"
        "omniwm_refresh"
        "OMNIWM_EVENT_CHANNEL=workspace-bar"
      ];
      RunAtLoad = true;
      KeepAlive = true;
      ThrottleInterval = 5;
      StandardOutPath = "/tmp/sketchybar_omniwm.log";
      StandardErrorPath = "/tmp/sketchybar_omniwm.log";
    };
  };
}
