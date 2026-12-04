{
  config,
  lib,
  useImmurok,
  ...
}:
{
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    # Preserve the Immurok setting ahead of any host-specific includes.
    extraOptionOverrides.IdentityAgent = lib.mkIf useImmurok config.home.sessionVariables.SSH_AUTH_SOCK;
    includes = [ "${config.home.homeDirectory}/.ssh/extra_config" ];
    settings."*" = {
      ForwardAgent = false;
      ServerAliveInterval = 60;
      ServerAliveCountMax = 5;
      Compression = false;
      AddKeysToAgent = "no";
      HashKnownHosts = true;
      UserKnownHostsFile = "${config.home.homeDirectory}/.ssh/known_hosts";
      ControlMaster = "auto";
      ControlPath = "${config.home.homeDirectory}/.ssh/master-%r@%n:%p";
      ControlPersist = "no";
    };
  };
}
