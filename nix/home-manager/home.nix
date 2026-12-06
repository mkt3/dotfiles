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
  dotfilesPaths = import ./paths.nix { inherit homeDirectory isDarwin; };
  syncPrivateCheckout = label: repository: checkout: ''
    PATH="${activationPath}:$PATH" \
      SSH_AUTH_SOCK="$(${lib.getExe' pkgs.gnupg "gpgconf"} --list-dirs agent-ssh-socket)" \
      run ${lib.getExe pkgs.bash} ${./_sync_private_checkout.sh} ${
        lib.escapeShellArgs [
          label
          repository
          checkout
        ]
      }
  '';
in
{
  _module.args.cjkSansFont = "Noto Sans CJK JP";
  _module.args.claudeConfigDir = "${config.xdg.configHome}/claude";
  _module.args.tmuxMainSessionName = "main_session";
  _module.args.dotfilesPaths = dotfilesPaths;

  home = {
    inherit username homeDirectory;
    stateVersion = "26.05";
    preferXdgDirectories = true;
    extraOutputsToInstall = [ "dev" ];
  };

  xdg.enable = true;

  # Keep the Git checkout available to graphical SKK clients on both NixOS and
  # macOS. The script never initiates interactive GitHub authentication.
  home.activation.sharedSKKDictionary = lib.mkIf isGUI (
    lib.hm.dag.entryAfter [ "writeBoundary" ] (
      syncPrivateCheckout "shared SKK dictionary" "mkt3/skk-dict" dotfilesPaths.skkDictionaryDir
    )
  );

  # Keep paper notes available to Zotero, Citar, and Org-roam on GUI hosts.
  # The script never overwrites local changes or starts GitHub authentication.
  home.activation.paperNotes = lib.mkIf isGUI (
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      ${syncPrivateCheckout "paper notes" "mkt3/paper-notes" dotfilesPaths.paperNotesDir}
      PATH="${activationPath}:$PATH" \
        run ${lib.getExe pkgs.bash} ${./_setup_paper_notes.sh} ${lib.escapeShellArgs [
          dotfilesPaths.paperNotesPapersDir
          dotfilesPaths.orgRoamDir
          dotfilesPaths.orgRoamPaperDir
        ]}
    ''
  );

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
