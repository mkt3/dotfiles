{ pkgs, config, ... }:
{
  home.packages = [ pkgs.ghq ];

  programs.git = {
    settings = {
      ghq = {
        root = "${config.home.homeDirectory}/workspace/ghq";
      };
    };
  };

  programs.zsh.siteFunctions.cdp = ''
    local session_path
    session_path=$(tmux display-message -p -t "''${TMUX_PANE:-}" \
      '#{?#{==:#{session_name},main_session},,#{session_path}}' 2>/dev/null) || session_path=
    \cd "''${session_path:-$HOME}"
  '';
}
