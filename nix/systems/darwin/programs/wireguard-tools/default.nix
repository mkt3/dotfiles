{
  config,
  lib,
  username,
  ...
}:
let
  paths = import ../../../../wireguard-paths.nix username;
  commands = [
    "${paths.wg} show interfaces"
  ]
  ++ lib.concatMap (name: [
    "${paths.wgQuick} up /etc/wireguard/${name}.conf"
    "${paths.wgQuick} down /etc/wireguard/${name}.conf"
  ]) config.dotfiles.wireguard.passwordlessProfiles;
in
{
  options.dotfiles.wireguard.passwordlessProfiles = lib.mkOption {
    type = lib.types.listOf (lib.types.strMatching "[a-zA-Z0-9_.-]{1,15}");
    default = [ ];
    example = [ "office" ];
    description = ''
      WireGuard profiles allowed to connect and disconnect without a password.
      Keep /etc/wireguard and the listed configuration files writable only by root.
    '';
  };

  config.security.sudo.extraConfig = ''
    ${username} ALL=(root) NOPASSWD: ${lib.concatStringsSep ", " commands}
  '';
}
