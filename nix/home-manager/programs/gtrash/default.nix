{
  config,
  isDarwin,
  isLinux,
  lib,
  pkgs,
  ...
}:
let
  retentionDays = 7;
  pruneCommand = [
    (lib.getExe pkgs.gtrash)
    "prune"
    "--day"
    (toString retentionDays)
    "--force"
  ];
  pruneEnvironment = {
    XDG_CONFIG_HOME = config.xdg.configHome;
    XDG_DATA_HOME = config.xdg.dataHome;
  };
in
{
  home.packages = [ pkgs.gtrash ];

  programs.zsh.siteFunctions.warn_rm = ''
    print -ru2 -- 'If you want to use rm really, then use "\rm" instead.'
    return 1
  '';
  programs.zsh.shellAliases.rm = "warn_rm";

  systemd.user.services.gtrash-prune = lib.mkIf isLinux {
    Unit.Description = "Prune trash older than ${toString retentionDays} days";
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
