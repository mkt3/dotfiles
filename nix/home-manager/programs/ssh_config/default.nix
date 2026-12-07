{ config, pkgs, ... }:
let
  sshDir = "${config.home.homeDirectory}/.ssh";
in
{
  lib.sshConfig = {
    extraConfigFile = "${sshDir}/extra_config";
    hostsPackage = pkgs.writeShellApplication {
      name = "ssh-config-hosts";
      text = builtins.readFile ./list-hosts.sh;
    };
  };

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    includes = [ config.lib.sshConfig.extraConfigFile ];
    settings."*" = {
      ForwardAgent = false;
      ServerAliveInterval = 60;
      ServerAliveCountMax = 5;
      Compression = false;
      AddKeysToAgent = "no";
      HashKnownHosts = true;
      UserKnownHostsFile = "${sshDir}/known_hosts";
      ControlMaster = "auto";
      ControlPath = "${sshDir}/master-%r@%n:%p";
      ControlPersist = "no";
    };
  };
}
