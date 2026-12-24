{
  pkgs,
  config,
  lib,
  isLinux,
  isDarwin,
  isGUI,
  dotfilesPaths,
  monospaceFont,
  orgClockChangeEvent,
  ...
}:
let
  elispDefconst = name: value: "(defconst ${name} ${builtins.toJSON value})";
  emacsConfigSource = ./README.org;
  emacsPackage = import ./package.nix { inherit pkgs isDarwin isGUI; };
  mdMermaid = import ./md-mermaid.nix { inherit pkgs isDarwin; };
  configuredEmacs = pkgs.emacsWithPackagesFromUsePackage {
    package = emacsPackage;
    config = emacsConfigSource;
    # README.org has ordinary Org Babel source blocks without :tangle headers.
    alwaysTangle = true;
    # Home Manager installs the generated configuration below.
    defaultInitFile = false;
    override = final: prev: {
      lean4-mode = final.melpaBuild {
        pname = "lean4-mode";
        version = "1.1.2";
        src = pkgs.fetchFromGitHub {
          owner = "leanprover-community";
          repo = "lean4-mode";
          rev = "32daa3e56120e6bfc88fcdfa297c4af04b3c08b0";
          hash = "sha256-Zn2f98bm9tykyg/T0TfP+KbiI+OVCT636anJ2+zkCuA=";
        };
        files = ''("*.el" "data")'';
        packageRequires = with final; [
          dash
          magit-section
          lsp-mode
        ];
      };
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
          "${emacsConfigSource}"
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
    "emacs/README.org".source = emacsConfigSource;
    "emacs/config.el".source = tangledEmacsConfig;
    "emacs/paths.el".text = ''
      ;;; paths.el -*- lexical-binding: t; -*-

      ${lib.optionalString isGUI ''
        (add-to-list 'load-path "${mdMermaid}")
        ${elispDefconst "md-mermaid-python-binary" (lib.getExe pkgs.python3)}
      ''}
      ${elispDefconst "my:monospace-font" monospaceFont}
      ${elispDefconst "my:ssh-hosts-command" (lib.getExe config.lib.sshConfig.hostsPackage)}
      ${elispDefconst "my:ssh-extra-config-file" config.lib.sshConfig.extraConfigFile}
      ${elispDefconst "my:d:data-dir" dotfilesPaths.dataDir}
      ${elispDefconst "my:d:personal-config" dotfilesPaths.personalConfigDir}
      ${elispDefconst "my:d:org" dotfilesPaths.orgDir}
      ${elispDefconst "my:d:org-roam" dotfilesPaths.orgRoamDir}
      ${elispDefconst "my:d:org-roam-paper" dotfilesPaths.orgRoamPaperDir}
      (defvar my:org-clock-current-task-file ${builtins.toJSON dotfilesPaths.orgClockTaskFile})
      ${elispDefconst "my:org-clock-change-event" orgClockChangeEvent}
      ${elispDefconst "my:d:paper-notes" dotfilesPaths.paperNotes.dir}
      ${elispDefconst "my:d:paper-notes-papers" dotfilesPaths.paperNotesPapersDir}
    '';
    "emacs/early-init.el".source = ./early-init.el;
    "emacs/calendar/download.sh" = lib.mkIf isLinux { source = ./calendar/download.sh; };
    "emacs/org-calendar-sync.el".source = ./org-calendar-sync.el;
    "emacs/init.el".source = ./init.el;
    "emacs/templates".source = ./templates;
    "emacs/ddskk.d" = {
      source = ./ddskk.d;
      recursive = true;
    };
    "emacs/SKK-JISYO.shared".source =
      config.lib.file.mkOutOfStoreSymlink dotfilesPaths.skkDictionaryFile;

    "zsh/defer.zsh".text = lib.optionalString isDarwin ''
      alias emacs="${config.home.homeDirectory}/Applications/Home\ Manager\ Apps/Emacs.app/Contents/MacOS/Emacs -nw"
    ''
    + lib.optionalString isLinux ''
      if [[ -f "/usr/lib/x86_64-linux-gnu/libnss_sss.so.2" ]]; then
        alias emacs="LD_PRELOAD=/usr/lib/x86_64-linux-gnu/libnss_sss.so.2 emacs -nw"
      else
        alias emacs="emacs -nw"
      fi
    '';
  };

  programs.zsh.envExtra = lib.mkAfter (
    lib.optionalString isGUI ''
      # password store
      export PASSWORD_STORE_DIR="${dotfilesPaths.personalConfigDir}/password-store"
    ''
  );

}
