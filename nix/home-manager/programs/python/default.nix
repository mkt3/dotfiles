{
  cjkSansFont,
  config,
  lib,
  ...
}:
{
  programs.matplotlib = {
    enable = true;
    config = {
      "font.serif" = cjkSansFont;
      "font.sans-serif" = cjkSansFont;
    };
  };

  programs.zsh.envExtra = lib.mkAfter ''
    # python
    export PYTHONDONTWRITEBYTECODE=1

    # ipython path
    export IPYTHONDIR="${config.xdg.configHome}/jupyter"
  '';
}
