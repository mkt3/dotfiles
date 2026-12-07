{
  catalogFile ? ../packages.toml,
  isDev ? false,
  isGUI ? false,
}:
let
  catalog = import ./package-catalog.nix {
    inherit catalogFile isDev isGUI;
    os = "ubuntu";
    method = "apt";
  };
in
builtins.concatStringsSep "\n" catalog.names
