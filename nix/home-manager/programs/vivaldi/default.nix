{
  pkgs,
  lib,
  isLinux,
  ...
}:
{
  programs.chromium = {
    enable = true;
    package = pkgs.vivaldi;
    commandLineArgs = lib.optionals isLinux [
      "--enable-features=WebUIDarkMode,UseOzonePlatform"
      "--force-dark-mode"
      "--ozone-platform=wayland"
      "--enable-wayland-ime"
    ];
  };
}
