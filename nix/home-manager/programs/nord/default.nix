{ config, pkgs, ... }:
let
  cursor = import ../../../cursor-theme.nix { inherit pkgs; };
  palettePath = configDir: "${configDir}/colors/nord.conf";
  qtAppearance = configDir: {
    style = "Fusion";
    custom_palette = true;
    color_scheme_path = "${config.xdg.configHome}/${palettePath configDir}";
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
    ${palettePath "qt5ct"}.source = ./qtct-nord.conf;
    ${palettePath "qt6ct"}.source = ./qtct-nord.conf;
  };
}
