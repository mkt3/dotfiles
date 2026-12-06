{ config, ... }:
let
  cheatsDir = "navi/cheats";
in
{
  programs.navi = {
    enable = true;
    enableZshIntegration = false;

    settings = {
      cheats = {
        paths = [
          "${config.xdg.configHome}/${cheatsDir}"
        ];
      };
      shell = {
        command = "zsh";
      };
      finder = {
        command = "fzf";
      };
      style = {
        tag = {
          color = "cyan";
          width_percentage = 26;
          min_width = 20;
        };
        comment = {
          color = "blue";
          width_percentage = 42;
          min_width = 45;
        };
        snippet = {
          color = "white";
        };
      };
    };
  };

  xdg.configFile = {
    ${cheatsDir}.source = ./cheats;
  };
}
