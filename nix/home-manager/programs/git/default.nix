{
  lib,
  pkgs,
  useImmurok,
  ...
}:
let
  notifyImmurok = message: ''
    ${lib.getExe' pkgs.coreutils "timeout"} --kill-after=1s 2s \
      ${lib.getExe' pkgs.libnotify "notify-send"} --urgency=critical \
      immurok ${lib.escapeShellArg message} \
      </dev/null >/dev/null 2>&1 &
  '';

  sshKeygenWithNotification = pkgs.writeShellScriptBin "ssh-keygen-with-notification" ''
    # Parse the options Git uses for SSH signing and verification.
    operation=
    while getopts ':Y:f:n:I:s:O:r:qv' option; do
      case "$option" in
        Y) operation=$OPTARG ;;
        f|n|I|s|O|r|q|v) ;;
        :|\?) break ;;
      esac
    done

    if [[ "$operation" == sign ]]; then
      ${notifyImmurok "Gitの署名を待っています。\nimmurokで指紋認証してください。"}
    fi

    exec ${lib.getExe' pkgs.openssh "ssh-keygen"} "$@"
  '';

  # Git recognizes OpenSSH by the executable name.
  gitSshWithNotification = pkgs.writeShellScriptBin "ssh" ''
    ${notifyImmurok "GitのSSH接続を開始しています。\n認証を求められたらimmurokで指紋認証してください。"}
    exec ${lib.getExe' pkgs.openssh "ssh"} "$@"
  '';
in
{
  programs.git = {
    enable = true;
    lfs.enable = true;

    settings = {
      gpg.ssh.program = lib.mkIf useImmurok (lib.getExe sshKeygenWithNotification);

      user = {
        name = "Makoto Morinaga";
        email = "makoto@mkt3.dev";
      };

      pull = {
        rebase = false;
      };
      url = {
        "git@github.com:" = {
          pushInsteadOf = "https://github.com/";
        };
      };
      init = {
        defaultBranch = "main";
      };
      fetch = {
        prune = true;
      };
      core = {
        ignorecase = false;
        precomposeunicode = true;
        quotepath = false;
        sshCommand = lib.mkIf useImmurok (lib.getExe gitSshWithNotification);
      };
      merge = {
        conflictstyle = "diff3";
      };
      diff = {
        colorMoved = "default";
      };
    };

    signing = {
      signByDefault = true;
    }
    // (
      if useImmurok then
        {
          format = "ssh";
          key = "key::ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBMPuXVn24cnFOoUdOittdOJsVMCLvQWqg8OpzEFs4JUlY/6R1o3C8WoNiK6dxoyjZgYRNh6D1BBw8yNlh9j5ams=";
        }
      else
        {
          format = "openpgp";
          key = "AB1322B5A83A7EA4FE4AF3BF8E8400751C7F4E16"; # gitleaks:allow (OpenPGP public key fingerprint)
        }
    );

    ignores = [
      ".DS_Store"
      ".direnv"
      ".venv"
    ];
  };
}
