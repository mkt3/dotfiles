{
  config,
  isDarwin,
  isLinux,
  lib,
  pkgs,
  ...
}:
let
  pruneCommand = [
    (lib.getExe pkgs.gtrash)
    "prune"
    "--day"
    "7"
    "--force"
  ];
  pruneEnvironment = {
    XDG_CONFIG_HOME = config.xdg.configHome;
    XDG_DATA_HOME = config.xdg.dataHome;
  };
in
{
  home.packages = [ pkgs.gtrash ];

  programs.zsh.shellAliases = {
    rm = "echo -e 'If you want to use rm really, then use \"\\\\rm\" instead.'; false";
    ping = "echo -e 'If you want to ping, consider using \"nc -zv <host> <port>\" to check specific service availability instead.'; false";
  };

  programs.zsh.envExtra = lib.mkAfter ''
    # gtrash
    GTRASH_PUT_RM_MODE="true"
  '';

  systemd.user.services.gtrash-prune = lib.mkIf isLinux {
    Unit.Description = "Prune trash older than seven days";
    Service = {
      Type = "oneshot";
      ExecStart = lib.hm.strings.escapeSystemdExecArgs pruneCommand;
      Environment = lib.mapAttrsToList (
        name: value: builtins.toJSON "${name}=${lib.replaceStrings [ "%" ] [ "%%" ] value}"
      ) pruneEnvironment;
    };
  };

  systemd.user.timers.gtrash-prune = lib.mkIf isLinux {
    Unit.Description = "Prune trash daily";
    Timer = {
      OnCalendar = "daily";
      Persistent = true;
    };
    Install.WantedBy = [ "timers.target" ];
  };

  launchd.agents.gtrash-prune = lib.mkIf isDarwin {
    enable = true;
    config = {
      ProgramArguments = pruneCommand;
      EnvironmentVariables = pruneEnvironment;
      # Run on login even if the Mac was powered off at midnight.
      RunAtLoad = true;
      StartCalendarInterval = [
        {
          Hour = 0;
          Minute = 0;
        }
      ];
    };
  };
}
