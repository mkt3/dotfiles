{
  lib,
  pkgs,
  ...
}:
let
  immurokSudoNotifier = pkgs.writeShellApplication {
    name = "immurok-sudo-notifier";
    runtimeInputs = [ pkgs.coreutils ];
    text = builtins.readFile ./immurok-sudo-notifier.sh;
  };
in
{
  launchd.user.agents.immurok-sudo-notifier.serviceConfig = {
    ProgramArguments = [ (lib.getExe immurokSudoNotifier) ];
    KeepAlive = true;
    LimitLoadToSessionType = "Aqua";
  };
}
