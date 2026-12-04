{ config, lib, ... }:
{
  lib.agentNotify.messages = {
    Stop = "turn complete";
    PermissionRequest = "approval required";
  };

  lib.agentNotify.command =
    title: message:
    lib.escapeShellArgs [
      "${config.home.homeDirectory}/.local/bin/notify.sh"
      title
      message
    ]
    + " >/dev/null 2>&1 || true";

  home.file.".local/bin/notify.sh" = {
    source = ./notify.sh;
    executable = true;
  };
}
