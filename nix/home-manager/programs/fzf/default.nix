{
  config,
  lib,
  isDarwin,
  ...
}:
let
  rgFiles = "rg --files --hidden";
  widgetFiles = "${rgFiles} --follow --ignore-file ${lib.escapeShellArg "${config.xdg.configHome}/ripgrep/ignore"}";
  darwinHomeExclusions = lib.optionalString isDarwin " --glob '!/{Applications,Library,Movies,Music,Pictures,Public}/**'";
in
{
  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
    defaultCommand = "${rgFiles} --glob '!.git'";
    defaultOptions = [
      "--reverse"
      "--border"
      "--ansi"
    ];

    fileWidget = {
      command = ''
        if [ "$PWD" -ef "$HOME" ]; then
          ${widgetFiles} --glob '!/.nix-profile'${darwinHomeExclusions}
        else
          ${widgetFiles}
        fi
      '';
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
    local pids
    pids=$(ps -ef | fzf -m --header-lines=1 --accept-nth=2) || return "$(fzf_exit_code "$?")"

    if [ -n "$pids" ]; then
      kill "-''${1:-TERM}" "''${(@f)pids}"
    fi
  '';
  programs.zsh.siteFunctions.fzf_exit_code = builtins.readFile ./exit-code.sh;
}
