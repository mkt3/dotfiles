{ lib, pkgs, username, ... }:
let
  wgVpn = pkgs.replaceVarsWith {
    src = ./wg_vpn.py;
    name = "wg-vpn";
    dir = "bin";
    isExecutable = true;
    replacements = {
      python = "${pkgs.python3}/bin/python3";
      wgBin = "${pkgs.wireguard-tools}/bin";
      sketchybar = lib.getExe pkgs.sketchybar;
    };
  };
  command = "${wgVpn}/bin/wg-vpn";
in
{
  environment.systemPackages = [ wgVpn ];
  security.sudo.extraConfig = ''
    ${username} ALL=(root) NOPASSWD: ${command} list, ${command} interfaces, ${command} up *, ${command} down *
  '';
}
