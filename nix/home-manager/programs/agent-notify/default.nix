{ config, lib, ... }:
let
  notifyScript = ".local/bin/notify.sh";
in
{
  lib.agentNotify.messages = {
    Stop = "turn complete";
    PermissionRequest = "approval required";
  };

  lib.agentNotify.command =
    title: message:
    lib.escapeShellArgs [
      "${config.home.homeDirectory}/${notifyScript}"
      title
      message
    ]
    + " >/dev/null 2>&1 || true";

  home.file.${notifyScript} = {
    source = ./notify.sh;
    executable = true;
  };
}
