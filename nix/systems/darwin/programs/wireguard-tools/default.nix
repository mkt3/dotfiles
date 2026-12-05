{
  username,
  ...
}:
let
  profileBin = "/etc/profiles/per-user/${username}/bin";
in
{
  security.sudo.extraConfig = ''
    ${username} ALL=(ALL) NOPASSWD: ${profileBin}/wg-quick up *, ${profileBin}/wg-quick down *, ${profileBin}/wg show *
  '';
}
