{
  pkgs,
  config,
  lib,
  isLinux,
  isDarwin,
  isGUI,
  dotfilesPaths,
  ...
}:
let
  emacsPackage = import ./package.nix { inherit pkgs isDarwin isGUI; };
  configuredEmacs = pkgs.emacsWithPackagesFromUsePackage {
    package = emacsPackage;
    config = ./README.org;
    # README.org has ordinary Org Babel source blocks without :tangle headers.
    alwaysTangle = true;
    # Home Manager installs the generated configuration below.
    defaultInitFile = false;
    override = _final: prev: {
      ox-hugo = prev.ox-hugo.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [ ./patches/ox-hugo-tangle-filepath.patch ];
      });
    };
    # These are not ELPA packages declared with :ensure in README.org.
    extraEmacsPackages =
      epkgs:
      [
        (epkgs.treesit-grammars.with-grammars (
          p: with p; [
            tree-sitter-bash
            tree-sitter-cuda
            tree-sitter-c
            tree-sitter-cpp
            tree-sitter-c-sharp
            tree-sitter-cmake
            tree-sitter-css
            tree-sitter-scss
            tree-sitter-sql
            tree-sitter-dockerfile
            tree-sitter-elisp
            tree-sitter-go
            tree-sitter-html
            tree-sitter-javascript
            tree-sitter-json
            tree-sitter-just
            tree-sitter-make
            tree-sitter-markdown
            tree-sitter-markdown-inline
            tree-sitter-latex
            tree-sitter-bibtex
            tree-sitter-nix
            tree-sitter-lua
            tree-sitter-python
            tree-sitter-ruby
            tree-sitter-rust
            tree-sitter-toml
            tree-sitter-tsx
            tree-sitter-typescript
            tree-sitter-typst
            tree-sitter-yaml
            tree-sitter-kdl
          ]
        ))
        epkgs.ghostel
      ]
      ++ lib.optionals isGUI [
        epkgs.pdf-tools
        epkgs.mu4e
      ];
  };
  darwinConfiguredEmacs = configuredEmacs.overrideAttrs (old: {
    # nix-mac-app-identity requires every file in Contents/MacOS to be Mach-O,
    # while emacsWithPackages puts a shell wrapper there. Use a native launcher
    # and keep the CLI wrappers in the separate darwinEmacsCli output.
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs.stdenv.cc ];
    buildCommand =
      old.buildCommand
      + ''
        appDirectory="$out/Applications/Emacs.app/Contents/MacOS"
        rm -f "$appDirectory/Emacs" "$appDirectory/.Emacs-wrapped"
        cp ${emacsPackage}/Applications/Emacs.app/Contents/MacOS/Emacs \
          "$appDirectory/.Emacs-wrapped"
        cp -RL ${emacsPackage}/Applications/Emacs.app/Contents/native-lisp \
          "$out/Applications/Emacs.app/Contents/native-lisp"
        chmod u+w "$appDirectory/.Emacs-wrapped"

        substitute ${./macos-app-wrapper.c} emacs-app-wrapper.c \
          --subst-var-by siteLisp "${old.deps}/share/emacs/site-lisp" \
          --subst-var-by nativeLisp "${old.deps}/share/emacs/native-lisp"
        cc -Os -Wall -Wextra -Werror emacs-app-wrapper.c -o "$appDirectory/Emacs"

        rm -rf "$out/bin"
      '';
  });
  darwinEmacsCli = pkgs.runCommand "emacs-with-packages-cli-${lib.getVersion emacsPackage}" { } ''
    mkdir -p "$out/bin"
    ln -s ${configuredEmacs}/bin/* "$out/bin/"
  '';
  tangledEmacsConfig = pkgs.runCommand "emacs-config.el" { } ''
    ${emacsPackage}/bin/emacs --batch -Q \
      --eval '(progn
        (require (quote org))
        (require (quote ob-tangle))
        (org-babel-tangle-file
          "${./README.org}"
          (getenv "out")
          "emacs-lisp"))'
    test -s "$out"
  '';
in
{
  home.packages = if isDarwin then [ darwinEmacsCli ] else [ configuredEmacs ];

  targets.darwin.appIdentity.apps = lib.optionals isDarwin [ darwinConfiguredEmacs ];

  xdg.desktopEntries = lib.optionalAttrs (isGUI && isLinux) {
    emacs = {
      name = "Emacs";
      genericName = "Text Editor";
      comment = "Edit text";

      exec = "env COLORTERM=truecolor GTK_IM_MODULE=xim emacs %F";

      icon = "emacs";
      type = "Application";
      terminal = false;
      categories = [
        "Development"
        "TextEditor"
      ];

      mimeType = [
        "text/english"
        "text/plain"
        "text/x-makefile"
        "text/x-c++hdr"
        "text/x-c++src"
        "text/x-chdr"
        "text/x-csrc"
        "text/x-java"
        "text/x-moc"
        "text/x-pascal"
        "text/x-tcl"
        "text/x-tex"
        "application/x-shellscript"
        "text/x-c"
        "text/x-c++"
      ];
    };
  };

  xdg.configFile = {
    "emacs/README.org".source = ./README.org;
    "emacs/config.el".source = tangledEmacsConfig;
    "emacs/paths.el".text = ''
      ;;; paths.el -*- lexical-binding: t; -*-

      (defconst my:ssh-hosts-command ${builtins.toJSON (lib.getExe config.lib.sshConfigHosts)})
      (defconst my:ssh-extra-config-file ${builtins.toJSON config.lib.sshConfig.extraConfigFile})
      (defconst my:d:data-dir ${builtins.toJSON dotfilesPaths.dataDir})
      (defconst my:d:org ${builtins.toJSON dotfilesPaths.orgDir})
      (defconst my:d:org-roam ${builtins.toJSON dotfilesPaths.orgRoamDir})
      (defconst my:d:org-roam-paper ${builtins.toJSON dotfilesPaths.orgRoamPaperDir})
      (defconst my:org-clock-task-file-name ${builtins.toJSON dotfilesPaths.orgClockTaskFileName})
      (defconst my:d:paper-notes ${builtins.toJSON dotfilesPaths.paperNotesDir})
      (defconst my:d:paper-notes-papers ${builtins.toJSON dotfilesPaths.paperNotesPapersDir})
    '';
    "emacs/early-init.el".source = ./early-init.el;
    "emacs/init.el".source = ./init.el;
    "emacs/templates".source = ./templates;
    "emacs/ddskk.d/init.el".source = ./ddskk.d/init.el;
    "emacs/ddskk.d/SKK-JISYO.lisp".source = ./ddskk.d/SKK-JISYO.lisp;
    "emacs/SKK-JISYO.shared".source =
      config.lib.file.mkOutOfStoreSymlink dotfilesPaths.skkDictionaryFile;

    "zsh/defer.zsh" = {
      text = lib.mkMerge (
        [
          ''
            if [[ "$TERM" == "dumb" ]]; then
              unsetopt zle
              unsetopt prompt_cr
              unsetopt prompt_subst
              unfunction precmd
              unfunction preexec
              PS1='$ '
            fi
          ''
        ]
        ++ lib.optionals isDarwin [
          ''
            alias emacs="${config.home.homeDirectory}/Applications/Home\ Manager\ Apps/Emacs.app/Contents/MacOS/Emacs -nw"
          ''
        ]
        ++ lib.optionals isLinux [
          ''
            if [[ -f "/usr/lib/x86_64-linux-gnu/libnss_sss.so.2" ]]; then
              alias emacs="LD_PRELOAD=/usr/lib/x86_64-linux-gnu/libnss_sss.so.2 emacs -nw"
            else
              alias emacs="emacs -nw"
            fi
          ''
        ]
      );
    };
  };

  programs.zsh.envExtra = lib.mkAfter (
    lib.optionalString isGUI ''
      # password store
      export PASSWORD_STORE_DIR="${config.home.homeDirectory}/Nextcloud/personal_config/password-store"
    ''
  );

}
