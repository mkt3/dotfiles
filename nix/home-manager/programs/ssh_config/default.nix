{ config, pkgs, ... }:
{
  lib.sshConfigHosts = pkgs.writeShellApplication {
    name = "ssh-config-hosts";
    text = builtins.readFile ./list-hosts.sh;
  };

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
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
