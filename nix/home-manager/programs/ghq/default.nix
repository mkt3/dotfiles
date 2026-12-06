{
  pkgs,
  dotfilesPaths,
  tmuxMainSessionName,
  ...
}:
{
  home.packages = [ pkgs.ghq ];

  programs.git.settings.ghq.root = dotfilesPaths.ghqRoot;

  programs.zsh.siteFunctions.cdp = ''
    local session_path=""
    if [[ -n "''${TMUX_PANE:-}" ]]; then
      session_path=$(tmux display-message -p -t "$TMUX_PANE" \
        '#{?#{==:#{session_name},${tmuxMainSessionName}},,#{session_path}}' 2>/dev/null) || session_path=
    fi
    \cd "''${session_path:-$HOME}"
  '';
}
