{
  config,
  pkgs,
  dotfilesPaths,
  ...
}:
{
  lib.omniwm.package = pkgs.callPackage ../../packages/omniwm { };

  home.packages = [ config.lib.omniwm.package ];

  xdg.configFile."omniwm" = {
    source = config.lib.file.mkOutOfStoreSymlink "${dotfilesPaths.dotfilesDir}/nix/home-manager/programs/omniwm/config";
    force = true;
  };
}
