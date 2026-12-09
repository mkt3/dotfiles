{
  pkgs,
  config,
  dotfilesPaths,
  os,
  isGUI,
  isLinux,
  lib,
  tmuxMainSessionName,
  ...
}:
let
  commonLanguage = "en_US.UTF-8";
  commonEditor = "vim";
  zshConfigDir = "${config.xdg.configHome}/zsh";
  personalZshenv = "${dotfilesPaths.personalConfigDir}/env/zshenv";

in
{
  programs.zsh = {
    enable = true;
    enableCompletion = true;

    dotDir = zshConfigDir;
    autocd = true;

    setOptions = [
      "NO_GLOB_DOTS"
      "NO_IGNORE_EOF"
      "NO_FLOW_CONTROL"
      "AUTO_PUSHD"
      "NO_BEEP"
      "NO_LIST_BEEP"
      "AUTO_LIST"
      "LIST_PACKED"
      "AUTO_PARAM_KEYS"
      "AUTO_PARAM_SLASH"
      "MARK_DIRS"
      "LIST_TYPES"
      "AUTO_MENU"
      "COMPLETE_IN_WORD"
      "MAGIC_EQUAL_SUBST"
      "COMPLETE_ALIASES"
      "EXTENDED_GLOB"
    ];

    envExtra = lib.mkMerge (
      [
        ''
          export LANGUAGE="${commonLanguage}"
          export LANG="${commonLanguage}"
          export LC_ALL="${commonLanguage}"
          export LC_CTYPE="${commonLanguage}"
        ''

        # Editor
        ''
          export CVSEDITOR=${commonEditor}
          export SVN_EDITOR=${commonEditor}
          export GIT_EDITOR=${commonEditor}
        ''

        # Pager and color
        ''
          export PAGER=less
          export COLORTERM="truecolor"
        ''

        # Zsh Session, Options, Path Load Logic
        ''
          export SHELL_SESSIONS_DISABLE=1

          if [ -z "$BASH_VERSION" ];then
            setopt no_global_rcs
          fi

          if [[ -z "$ZSH_PATH_LOADED" ]]; then
            source "${zshConfigDir}/env.sh"
            export ZSH_PATH_LOADED=1
          fi
        ''
      ]
      ++ lib.optionals (os == "ubuntu" && !isGUI) [
        ''
          # Slurm office locality settings are provided by the Ubuntu host.
          if [ -r /etc/profile.d/slurm-office-locality.sh ]; then
            source /etc/profile.d/slurm-office-locality.sh
          fi
        ''
      ]
      ++ lib.optionals isGUI [
        ''
          # personal env
          if [ -f "${personalZshenv}" ]; then
            source "${personalZshenv}"
          fi
        ''
      ]
    );

    initContent = lib.mkBefore ''
       # https://zenn.dev/fuzmare/articles/zsh-plugin-manager-cache
       zmodload -F zsh/stat b:zstat 2>/dev/null

       # source command override technique
       function source {
         ensure_zcompiled "$1"
         builtin source "$@"
       }

       function ensure_zcompiled {
         local src="$1"

         src=''${src:a}

         [[ "$src" == "${config.home.homeDirectory}/"* ]] || return 0

         [[ -e "$src" ]] || return 0

         local compiled="$1.zwc"

         local src_mtime compiled_mtime
         local -a src_stat compiled_stat

         zstat -L -A src_stat +mtime "$src" || return 0
         src_mtime=$src_stat[1]

         if [[ -e "$compiled" ]]; then
           zstat -A compiled_stat +mtime "$compiled" || return 0
           compiled_mtime=$compiled_stat[1]
         else
           compiled_mtime=0
         fi

         if (( src_mtime > compiled_mtime )); then
           echo "Compiling $src"
           zcompile "$src"
         fi
       }

      bindkey -e
      sheldon_cache="${config.xdg.configHome}/sheldon/sheldon.zsh"
      sheldon_header="# ${builtins.hashFile "sha256" ./plugins.toml} ${pkgs.sheldon.version}"
      sheldon_cache_is_current() {
        local cached_header
        [[ -s "$sheldon_cache" ]] &&
          IFS= read -r cached_header < "$sheldon_cache" &&
          [[ "$cached_header" == "$sheldon_header" ]]
      }
      rebuild_sheldon_cache() (
        init=$(sheldon source) && [[ -n "$init" ]] || exit 1
        tmp=$(mktemp "$sheldon_cache.XXXXXX") || exit 1
        trap 'command rm -f -- "$tmp"' EXIT
        print -rl -- "$sheldon_header" "$init" > "$tmp" &&
          command rm -f -- "$sheldon_cache.zwc" &&
          mv -f -- "$tmp" "$sheldon_cache"
      )
      if sheldon_cache_is_current || rebuild_sheldon_cache; then
        source "$sheldon_cache"
      fi
      unfunction sheldon_cache_is_current rebuild_sheldon_cache
      unset sheldon_cache sheldon_header

      source "${zshConfigDir}/no_defer.zsh"
      if (( $+functions[zsh-defer] )); then
        zsh-defer source "${zshConfigDir}/defer.zsh"
        zsh-defer unfunction source
      else
        source "${zshConfigDir}/defer.zsh"
        unfunction source
      fi
    '';

    history = {
      path = "${config.xdg.dataHome}/zsh/zsh_history";
      size = 50000;
      ignoreAllDups = true;
      findNoDups = true;
      ignoreSpace = true;
      share = true;
      expireDuplicatesFirst = true;
      extended = true;
      ignorePatterns = [
        "*TOKEN*=*"
        "*KEY*=*"
        "*SECRET*=*"
        "*PASSWORD*=*"
        "*[Aa]uthorization:*"
        "*--token[[:space:]=]*"
        "*--api-key[[:space:]=]*"
        "*--password[[:space:]=]*"
        "ls"
        "ls *"
        "cd"
        "cd *"
        "pwd"
        "exit"
      ];
    };

    siteFunctions.wea = ''
      curl -H "Accept-Language: ${commonLanguage}" --compressed "https://wttr.in/''${1:-Tokyo}"
    '';

    siteFunctions.mmdc = ''
      local chrome
      if chrome=$(command -v google-chrome-stable); then
        PUPPETEER_EXECUTABLE_PATH="$chrome" command mmdc "$@"
      else
        command mmdc "$@"
      fi
    '';

    siteFunctions.warn_ping = ''
      print -ru2 -- 'If you want to ping, consider using "nc -zv <host> <port>" to check specific service availability instead.'
      return 1
    '';

    shellAliases = {
      ping = "warn_ping";
      wget = "wget --hsts-file=\"${config.xdg.cacheHome}/wget-hsts\"";
      sudo = "TERM=xterm-256color sudo";
      grep = "grep --color=auto";
      cp = "cp -i";
      mv = "mv -i";
      history = "history -i";
    }
    // lib.optionalAttrs isLinux {
      open = "xdg-open";
    };
  };

  xdg.configFile = {
    "zsh/no_defer.zsh" = {
      source = pkgs.replaceVars ./no_defer.zsh {
        mainSessionName = lib.escapeShellArg tmuxMainSessionName;
      };
    };

    "zsh/env.sh" = {
      source = ./env.sh;
    };

    "zsh-abbr/user-abbreviations".source = ./abbreviations;

    "zsh/defer.zsh" = {
      text = ''
        # rehash
        zstyle ":completion:*:commands" rehash 1

        # terminal title
        echo -ne "\x1b]0;$HOST\x1b\\"
      '';
    };
    "sheldon/plugins.toml".source = ./plugins.toml;
  };

  programs.dircolors = {
    enable = true;
    enableZshIntegration = true;
  };

  home.packages = [ pkgs.sheldon ];
}
