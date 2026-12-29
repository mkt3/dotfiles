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
  omniwmLogrotateConfig = pkgs.writeText "sketchybar-omniwm-logrotate.conf" ''
    "${omniwmLogFile}" {
      daily
      maxsize 1M
      rotate 1
      compress
      missingok
      notifempty
      # launchd keeps the watch process's output descriptors open.
      copytruncate
    }
  '';
  omniwmRefreshEvent = "omniwm_refresh";
  omniwmPathPrefix = "/etc/profiles/per-user/$USER/bin:/run/current-system/sw/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin";
  pluginReplacements = {
    "omniwm/click.sh".PATH_PREFIX = omniwmPathPrefix;
    "omniwm/state.sh".REFRESH_EVENT = lib.escapeShellArg omniwmRefreshEvent;
    "omniwm/refresh.sh" = {
      PATH_PREFIX = omniwmPathPrefix;
      LOG_FILE = lib.escapeShellArg omniwmLogFile;
    };
    "org-task.sh".TASK_FILE = lib.escapeShellArg dotfilesPaths.orgClockTaskFile;
  };
  installPlugin = path: replacements: ''
    install -m755 ${pkgs.replaceVars (./plugins + "/${path}") replacements} "$out/plugins/${path}"
  '';
  taskReminder = import ../../../build-swift-binary.nix {
    inherit pkgs;
    name = "org-task-reminder";
    # Embed the calendar so the launch agent works offline without Python.
    src = pkgs.runCommand "task-reminder.swift" {
      nativeBuildInputs = [ (pkgs.python3.withPackages (ps: [ ps.holidays ])) ];
    } ''
      python - <<'PY' > "$out"
      from pathlib import Path
      import holidays

      dates = holidays.JP(years=range(2020, 2100))
      source = Path("${./task-reminder.swift}").read_text()
      print(source.replace("@japanHolidays@", " ".join(map(str, sorted(dates)))))
      PY
    '';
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
    ];
  };

  home.packages = [ taskReminder ];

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

  launchd.agents.sketchybar-omniwm-logrotate = {
    enable = true;
    config = {
      ProgramArguments = [
        (lib.getExe pkgs.logrotate)
        "--state"
        "${omniwmLogFile}.status"
        "${omniwmLogrotateConfig}"
      ];
      StartInterval = 3600;
      LimitLoadToSessionType = "Aqua";
    };
  };

  launchd.agents.sketchybar-omniwm-watch = {
    enable = true;
    config = {
      ProgramArguments = [
        (lib.getExe' pkgs.omniwm "omniwmctl")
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
