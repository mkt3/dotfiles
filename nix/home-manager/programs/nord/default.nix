{ config, pkgs, ... }:
let
  cursor = import ../../../cursor-theme.nix { inherit pkgs; };
  qtAppearance = configDir: {
    style = "Fusion";
    custom_palette = true;
    color_scheme_path = "${config.xdg.configHome}/${configDir}/colors/nord.conf";
    icon_theme = config.gtk.iconTheme.name;
  };
in
{
  home.pointerCursor = {
    enable = true;
    inherit (cursor) package name size;
    hyprcursor.enable = true;
    gtk.enable = true;
    x11.enable = true;
  };

  gtk = {
    enable = true;
    theme = {
      package = pkgs.nordic;
      name = "Nordic";
    };
    iconTheme = {
      package = pkgs.nordzy-icon-theme;
      name = "Nordzy-dark";
    };
  };

  qt = {
    enable = true;
    platformTheme.name = "qtct";
    style.name = "fusion";
    qt5ctSettings.Appearance = qtAppearance "qt5ct";
    qt6ctSettings.Appearance = qtAppearance "qt6ct";
  };

  xdg.configFile = {
    "qt5ct/colors/nord.conf".source = ./qtct-nord.conf;
    "qt6ct/colors/nord.conf".source = ./qtct-nord.conf;
  };
}
