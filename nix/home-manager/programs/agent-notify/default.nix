{ config, lib, ... }:
let
  notifyScript = ".local/bin/notify.sh";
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
        "${config.home.homeDirectory}/${notifyScript}"
        title
        message
      ]
      + " >/dev/null 2>&1 || true";
    timeout = 5;
  };

  home.file.${notifyScript} = {
    source = ./notify.sh;
    executable = true;
  };
}
