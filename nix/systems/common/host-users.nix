{
  platform,
  hostname,
  username,
  homeDirectory,
  pkgs,
  ...
}:
{
  nixpkgs.hostPlatform = platform;
  networking.hostName = hostname;

  users.users."${username}" = {
    home = homeDirectory;
    description = username;
    shell = pkgs.zsh;
  };

  nix.settings = (import ../../common-nix-settings.nix) // {
    download-buffer-size = 134217728;
    trusted-users = [ username ];
  };

  programs.zsh = {
    enable = true;
    enableCompletion = false;
  };
}
