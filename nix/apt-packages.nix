let
  host = builtins.fromJSON (builtins.readFile ./host.json);
  catalog = import ./package-catalog.nix {
    catalogFile = ./packages.toml;
    inherit (host) isDev isGUI;
    os = "ubuntu";
    method = "apt";
  };
in
builtins.concatStringsSep "\n" catalog.names
