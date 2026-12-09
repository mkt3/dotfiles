{ pkgs, ... }:
{
  home.packages = [ pkgs.ripgrep ];

  xdg.configFile."ripgrep/ignore" = {
    text = ''
      # global
      .cache/
      .local/
      **/.git/*

      .DS_Store
      .localized
    '';
  };
}
