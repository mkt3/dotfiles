{
  config,
  pkgs,
  dotfilesDir,
  ...
}:
{
  lib.omniwm.package = pkgs.callPackage ../../packages/omniwm { };

  home.packages = [ config.lib.omniwm.package ];

  xdg.configFile."omniwm" = {
    source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/nix/home-manager/programs/omniwm/config";
    force = true;
  };
}
