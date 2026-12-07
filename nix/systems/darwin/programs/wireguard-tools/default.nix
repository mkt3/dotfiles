{
  username,
  ...
}:
let
  paths = import ../../../../wireguard-paths.nix username;
in
{
  security.sudo.extraConfig = ''
    ${username} ALL=(ALL) NOPASSWD: ${paths.wgQuick} up *, ${paths.wgQuick} down *, ${paths.wg} show *
  '';
}
