{ config, ... }:

let
  flake = "${config.xdg.configHome}/nix";
in
{
  programs.nh = {
    enable = true;
    inherit flake;
    osFlake = flake;
    homeFlake = flake;
    darwinFlake = flake;
  };
}
