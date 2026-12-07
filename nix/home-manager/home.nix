{
  config,
  lib,
  pkgs,
  os,
  isDarwin,
  isGUI,
  username,
  homeDirectory,
  nix-index-database,
  nix-mac-app-identity,
  ...
}:
let
  activationPath = lib.makeBinPath [
    pkgs.coreutils
    pkgs.git
    pkgs.gh
    pkgs.openssh
  ];
  dotfilesPaths = import ./paths.nix {
    inherit homeDirectory isDarwin;
    inherit (config.xdg) stateHome;
  };
  syncPrivateCheckout = label: checkout: ''
    PATH="${activationPath}:$PATH" \
      SSH_AUTH_SOCK="$(${lib.getExe' pkgs.gnupg "gpgconf"} --list-dirs agent-ssh-socket)" \
      run ${lib.getExe pkgs.bash} ${./_sync_private_checkout.sh} ${
        lib.escapeShellArgs [
          label
          checkout.repository
          checkout.dir
        ]
      }
  '';
in
{
  _module.args.cjkSansFont = "Noto Sans CJK JP";
  _module.args.monospaceFont = "PlemolJP Console NF";
  _module.args.claudeConfigDir = "${config.xdg.configHome}/claude";
  _module.args.tmuxMainSessionName = "main_session";
  _module.args.orgClockChangeEvent = "org_clock_change";
  _module.args.dotfilesPaths = dotfilesPaths;

  home = {
    inherit username homeDirectory;
    stateVersion = "26.05";
    preferXdgDirectories = true;
    extraOutputsToInstall = [ "dev" ];
  };

  xdg.enable = true;

  home.activation = lib.mkIf isGUI {
    # Keep the Git checkout available to graphical SKK clients on both NixOS and
    # macOS. The script never initiates interactive GitHub authentication.
    sharedSKKDictionary = lib.hm.dag.entryAfter [ "writeBoundary" ] (
      syncPrivateCheckout "shared SKK dictionary" dotfilesPaths.skkDictionary
    );

    # Keep paper notes available to Zotero, Citar, and Org-roam on GUI hosts.
    # The script never overwrites local changes or starts GitHub authentication.
    paperNotes = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      ${syncPrivateCheckout "paper notes" dotfilesPaths.paperNotes}
      PATH="${activationPath}:$PATH" \
        run ${lib.getExe pkgs.bash} ${./_setup_paper_notes.sh} ${lib.escapeShellArgs [
          dotfilesPaths.paperNotesPapersDir
          dotfilesPaths.orgRoamDir
          dotfilesPaths.orgRoamPaperDir
        ]}
    '';
  };

  imports = [
    ./catalog-packages.nix
    nix-index-database.homeModules.default
    nix-mac-app-identity.homeManagerModules.default
  ];

  programs = {
    home-manager.enable = true;
    nix-index-database.comma.enable = true;
  };

  nix = {
    settings = import ../common-nix-settings.nix;

    gc = lib.mkIf (os == "ubuntu") {
      automatic = true;
      dates = "daily";
      options = import ../gc-options.nix;
    };
  };
}
