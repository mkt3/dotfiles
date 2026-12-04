{
  config,
  pkgs,
  dotfilesPaths,
  ...
}:
let
  omniwm = pkgs.callPackage ../../packages/omniwm { };
in
{
  home.packages = [ omniwm ];

  xdg.configFile."omniwm" = {
    source = config.lib.file.mkOutOfStoreSymlink "${dotfilesPaths.dotfilesDir}/nix/home-manager/programs/omniwm/config";
    force = true;
  };
}
