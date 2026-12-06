{ config, lib, ... }:
{
  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
    defaultCommand = "rg --files --hidden --glob '!.git'";
    defaultOptions = [
      "--reverse"
      "--border"
      "--ansi"
    ];

    fileWidget = {
      command = "rg --files --hidden --follow --ignore-file ${lib.escapeShellArg "${config.xdg.configHome}/ripgrep/ignore"}";
      options = [
        "--preview 'bat --color=always --style=header,grid --line-range :100 -- {}'"
      ];
    };

    tmux = {
      enableShellIntegration = true;
      shellIntegrationOptions = [
        "-p 80%"
      ];
    };
  };

  programs.zsh.siteFunctions.fkill = ''
    local pid
    pid=$(ps -ef | fzf -m --header-lines=1 --accept-nth=2) || return 0

    if [ -n "$pid" ]; then
      printf '%s\n' "$pid" | xargs kill "-''${1:-9}"
    fi
  '';
}
