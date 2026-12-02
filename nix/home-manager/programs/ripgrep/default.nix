{ pkgs, ... }:
{
  home.packages = [ pkgs.ripgrep ];

  xdg.configFile."ripgrep/ignore" = {
    text = ''
      # global
      .cache/
      .local/
      **/.git/*

      # for macos
      Applications/
      Library/
      Movies/
      Music/
      Pictures/
      Public/
      .DS_Store
      .localized
    '';
  };
}
