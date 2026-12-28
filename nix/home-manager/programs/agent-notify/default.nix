{ lib, pkgs, ... }:
let
  notify = pkgs.writeShellApplication {
    name = "agent-notify";
    runtimeInputs = [
      pkgs.hostname
      pkgs.coreutils
      pkgs.tmux
    ];
    text = builtins.readFile ./notify.sh;
  };
in
{
  lib.agentNotify.messages = {
    Stop = "turn complete";
    PermissionRequest = "approval required";
  };

  lib.agentNotify.hook = title: message: {
    type = "command";
    command =
      lib.escapeShellArgs [
        (lib.getExe notify)
        title
        message
      ]
      + " >/dev/null 2>&1 || true";
    timeout = 5;
  };

}
