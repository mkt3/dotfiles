{ config, lib, pkgs, ... }:
let
  prefix = "${config.xdg.dataHome}/npm";
  npmBin = "${prefix}/bin";
in
{
  programs.npm = {
    enable = true;
    package = pkgs.nodejs;
    settings = {
      inherit prefix;
      cache = "${config.xdg.cacheHome}/npm";
      init-module = "${config.xdg.configHome}/npm/config/npm-init.js";
    };
  };

  home.sessionPath = [ npmBin ];
  # The Darwin shell setup rebuilds PATH after the session variables are loaded.
  programs.zsh.envExtra = lib.mkAfter ''
    if [[ ":$PATH:" != *:${lib.escapeShellArg npmBin}:* ]]; then
      path+=(${lib.escapeShellArg npmBin})
    fi
  '';
}
