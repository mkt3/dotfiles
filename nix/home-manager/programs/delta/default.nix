{ config, lib, ... }:
{
  programs.delta = {
    enable = true;
    options = {
      dark = true;
      navigate = true;
      line-numbers = true;
      syntax-theme = config.programs.bat.config.theme;
    };
  };

  programs.zsh.initContent = lib.mkBefore ''
    fpath+=(${config.programs.bat.package}/share/zsh/site-functions ${config.programs.delta.package}/share/zsh/site-functions)
  '';
}
