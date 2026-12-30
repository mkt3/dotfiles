{
  config,
  pkgs,
  lib,
  tmuxMainSessionName,
  dotfilesPaths,
  ...
}:
let
  statusInterval = "5";
  popup = "popup -w90% -h90%";
  nord = import ../nord/palette.nix;
  resetAttributes = "nobold,noitalics,nounderscore";
  windowStatusFormat =
    fg: bg:
    let
      colors = "fg=${fg},bg=${bg}";
    in
    "#[fg=${nord.background},bg=${bg},${resetAttributes}] "
    + "#[${colors}]#I "
    + "#[${colors},${resetAttributes}] "
    + "#[${colors}]#W #{?window_zoomed_flag, ,} "
    + "#[fg=${bg},bg=${nord.background},${resetAttributes}]";
  tmuxSession = pkgs.writeShellApplication {
    name = "tmux-session";
    runtimeEnv.TMUX_MAIN_SESSION_NAME = tmuxMainSessionName;
    runtimeEnv.GHQ_ROOT = dotfilesPaths.ghqRoot;
    runtimeInputs = [
      config.programs.tmux.package
      config.programs.fzf.package
      pkgs.ghq
      pkgs.coreutils
    ];
    text = builtins.readFile ../fzf/exit-code.sh + builtins.readFile ./tmux-session.sh;
  };
  tmuxNavi = pkgs.writeShellApplication {
    name = "tmux-navi";
    runtimeInputs = [
      config.programs.tmux.package
      config.programs.navi.package
      config.programs.fzf.package
    ];
    text = builtins.readFile ./tmux-navi.sh;
  };
in
{
  home.packages = [
    tmuxSession
    tmuxNavi
  ];

  programs.tmux = {
    enable = true;
    aggressiveResize = true;
    baseIndex = 1;
    clock24 = true;
    escapeTime = 0;
    focusEvents = true;
    keyMode = "vi";
    terminal = "tmux-256color";
    historyLimit = 10000;
    shortcut = "q";
    secureSocket = true;
    shell = lib.getExe pkgs.zsh;
    newSession = true;
    customPaneNavigationAndResize = true;
    resizeAmount = 5;
    mouse = true;

    plugins = with pkgs; [
      {
        plugin = tmuxPlugins.extrakto;
        extraConfig = ''
          set -g @extrakto_split_direction "a"
          set -g @extrakto_clip_tool_run "tmux_osc52"
        '';
      }
      {
        plugin = tmuxPlugins.jump;
        extraConfig = "set -g @jump-key 'q'";
      }
      tmuxPlugins.sensible
      tmuxPlugins.yank
      # tmuxPlugins.nord
    ];
    extraConfig = ''
      set -s extended-keys on
      set -g set-clipboard on
      set -g allow-passthrough on

      # hook_client identifies the affected terminal even after detach or a switch from another client.
      set-hook -g client-attached 'run-shell "${lib.getExe tmuxSession} --publish #{q:hook_client}"'
      set-hook -g client-session-changed 'run-shell "${lib.getExe tmuxSession} --publish #{q:hook_client}"'
      set-hook -g client-detached 'run-shell "${lib.getExe tmuxSession} --clear #{q:hook_client}"'

      bind r source-file ${config.xdg.configHome}/tmux/tmux.conf \; display "tmux.conf has been reloaded"

      bind 0 select-window -t 10

      bind | split-window -h

      bind - split-window -v

      bind -r C-h select-window -t :-
      bind -r BSpace select-window -t :-
      bind -r C-l select-window -t :+
      bind C-o select-pane -t :.+

      # 24bit color端末を使用する
      if-shell -F "#{!:#{m:* $TERM:Tc *, #{terminal-overrides} }}" {
        set-option -sa terminal-overrides ",$TERM:Tc"
      }

      # ウィンドウを閉じた時に番号を詰める
      set-option -g renumber-windows on

      # status
      set -g status-position top
      set -g status-interval ${statusInterval}

      ## ヴィジュアルノーティフィケーションを無効にする
      setw -g monitor-activity off
      set -g visual-activity off

      bind t ${popup} -E btm -b
      bind b ${popup} -E btm
      bind g ${popup} -d '#{pane_current_path}' -E lazygit
      bind p ${popup} -E 'k9s -A'
      bind o ${popup} -E ${config.home.profileDirectory}/bin/tmux-session
      bind n ${popup} -E ${config.home.profileDirectory}/bin/tmux-navi

      set-option -g status-left-length 60
      set-option -g status-right-length 60

      set -gu default-command

      ## Nord
      set-option -g status-style "bg=${nord.background},fg=${nord.text}"
      set-option -g pane-border-style "bg=default,fg=${nord.muted}"
      set-option -g pane-active-border-style "bg=default,fg=${nord.accent}"
      set-option -g display-panes-colour "${nord.muted}"
      set-option -g display-panes-active-colour "${nord.accent}"
      set-option -g message-style "bg=${nord.selection},fg=${nord.textBright}"
      set-option -g mode-style "bg=${nord.accent},fg=${nord.background}"
      set-option -g popup-style "bg=${nord.background},fg=${nord.text}"
      set-option -g popup-border-style "bg=${nord.background},fg=${nord.muted}"
      set-option -g status-left "#[fg=${nord.background},bg=${nord.accent},bold] #h:#[fg=${nord.background},bg=${nord.accent},nobold]#S #[fg=${nord.accent},bg=${nord.background},${resetAttributes}]"
      set-option -g status-right "#[fg=${nord.selection},bg=${nord.background},${resetAttributes}]#[fg=${nord.text},bg=${nord.selection}] #(tmux-mem-cpu-load --interval ${statusInterval} -a 1  -g 0) "
      set-option -g window-status-format "${windowStatusFormat nord.text nord.selection}"
      set-option -g window-status-current-format "${windowStatusFormat nord.background nord.accent}"
      set-option -g window-status-separator ""
    '';
  };
}
