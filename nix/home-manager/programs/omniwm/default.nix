{
  config,
  pkgs,
  dotfilesDir,
  ...
}:
{
  home.packages = [ pkgs.omniwm ];

  xdg.configFile."omniwm" = {
    source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/nix/home-manager/programs/omniwm/config";
    force = true;
  };
}
