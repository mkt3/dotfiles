{ pkgs, ... }:
let
  cmigemo = pkgs.callPackage ../../packages/cmigemo { };
in
{
  home.packages = [ cmigemo ];

  home.sessionVariables.CMIGEMO_DICT = "${cmigemo}/share/cmigemo/utf-8/migemo-dict";
}
