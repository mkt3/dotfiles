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
    local pids fzf_status
    pids=$(ps -ef | fzf -m --header-lines=1 --accept-nth=2) || {
      fzf_status=$?
      case $fzf_status in
        1|130) return 0 ;;
        *) return "$fzf_status" ;;
      esac
    }

    if [ -n "$pids" ]; then
      kill "-''${1:-9}" "''${(@f)pids}"
    fi
  '';
}
