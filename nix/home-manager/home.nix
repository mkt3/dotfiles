{
  lib,
  pkgs,
  os,
  isGUI,
  username,
  homeDirectory,
  useImmurok,
  nix-index-database,
  nix-mac-app-identity,
  ...
}:
let
  immurokSocket = "/run/immurok/agent.sock";
  activationAgent =
    if useImmurok then
      immurokSocket
    else
      "$(${lib.getExe' pkgs.gnupg "gpgconf"} --list-dirs agent-ssh-socket)";
  activationPath = lib.makeBinPath [
    pkgs.coreutils
    pkgs.git
    pkgs.gh
    pkgs.openssh
  ];
  paperNotesDir = "${homeDirectory}/workspace/ghq/github.com/mkt3/paper-notes";
  syncPrivateCheckout = label: repository: checkout: ''
    PATH="${activationPath}:$PATH" \
      SSH_AUTH_SOCK="${activationAgent}" \
      ${lib.getExe pkgs.bash} ${./_sync_private_checkout.sh} ${
        lib.escapeShellArgs [
          label
          repository
          checkout
        ]
      }
  '';
in
{
  home = {
    inherit username homeDirectory;
    sessionVariables.SSH_AUTH_SOCK = lib.mkIf useImmurok immurokSocket;
    stateVersion = "26.05";
    preferXdgDirectories = true;
    extraOutputsToInstall = [ "dev" ];
  };

  # gpg-agent still provides its SSH socket for per-host IdentityAgent settings.
  sshAuthSock.enable = lib.mkIf useImmurok (lib.mkForce false);
  systemd.user.sessionVariables.SSH_AUTH_SOCK = lib.mkIf useImmurok immurokSocket;

  xdg.enable = true;

  # Keep the Git checkout available to graphical SKK clients on both NixOS and
  # macOS. The script never initiates interactive GitHub authentication.
  home.activation.sharedSKKDictionary = lib.mkIf isGUI (
    lib.hm.dag.entryAfter [ "writeBoundary" ] (
      syncPrivateCheckout "shared SKK dictionary" "mkt3/skk-dict"
        "${homeDirectory}/workspace/ghq/github.com/mkt3/skk-dict"
    )
  );

  # Keep paper notes available to Zotero, Citar, and Org-roam on GUI hosts.
  # The script never overwrites local changes or starts GitHub authentication.
  home.activation.paperNotes = lib.mkIf isGUI (
    lib.hm.dag.entryAfter [ "sharedSKKDictionary" ] ''
      ${syncPrivateCheckout "paper notes" "mkt3/paper-notes" paperNotesDir}
      PATH="${activationPath}:$PATH" \
        ORG_ROAM_DIR="${homeDirectory}/${
          if os == "darwin" then "GoogleDrive/local_data_dir" else "Nextcloud"
        }/orgnotes/roam" \
        ${lib.getExe pkgs.bash} ${./_setup_paper_notes.sh} ${lib.escapeShellArg paperNotesDir}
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
    settings = {
      use-xdg-base-directories = true;
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      cores = 0;
    };

    gc = lib.mkIf (os == "ubuntu") {
      automatic = true;
      dates = "daily";
      options = "--delete-older-than 7d";
    };
  };
}
