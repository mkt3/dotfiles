{ useImmurok, ... }:
{
  programs.git = {
    enable = true;
    lfs.enable = true;

    settings = {
      user = {
        name = "Makoto Morinaga";
        email = "makoto@mkt3.dev";
      };

      pull = {
        rebase = false;
      };
      url = {
        "git@github.com:" = {
          pushInsteadOf = "https://github.com";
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
