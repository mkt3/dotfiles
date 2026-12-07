username:
let
  profileBin = "/etc/profiles/per-user/${username}/bin";
in
{
  wg = "${profileBin}/wg";
  wgQuick = "${profileBin}/wg-quick";
}
