{
  config,
  pkgs,
  ...
}:
{
  home.packages = [
    (pkgs.azure-cli.withExtensions [ pkgs.azure-cli-extensions.bastion ])
  ];

  home.sessionVariables.AZURE_CONFIG_DIR = "${config.xdg.dataHome}/azure";
}
