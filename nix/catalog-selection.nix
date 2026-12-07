{
  pkgs,
  lib,
  catalogFile ? ./packages.toml,
  programsDir,
  os,
  isDev,
  isGUI,
  methods,
}:
let
  loadCatalog =
    method:
    let
      catalog = import ./package-catalog.nix {
        inherit catalogFile os isDev isGUI method;
      };
    in
    import ./classify-nix-entries.nix {
      inherit programsDir;
      inherit (catalog) entries;
    };
  catalogs = map loadCatalog methods;
  moduleNames = lib.concatMap (catalog: catalog.moduleNames) catalogs;
  packageNames = lib.concatMap (catalog: catalog.packageNames) catalogs;
  resolvePackage =
    name:
    lib.attrByPath (lib.splitString "." name) (throw "package not found in nixpkgs: ${name}") pkgs;
in
{
  modules = map (name: programsDir + "/${name}") moduleNames;
  packages = map resolvePackage packageNames;
}
