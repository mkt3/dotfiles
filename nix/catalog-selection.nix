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
  entriesForMethod =
    method:
    (import ./package-catalog.nix {
      inherit
        catalogFile
        os
        isDev
        isGUI
        method
        ;
    }).entries;
  classified = import ./classify-nix-entries.nix {
    inherit programsDir;
    entries = lib.concatMap entriesForMethod methods;
  };
  resolvePackage =
    name:
    lib.attrByPath (lib.splitString "." name) (throw "package not found in nixpkgs: ${name}") pkgs;
in
{
  modules = map (name: programsDir + "/${name}") classified.moduleNames;
  packages = map resolvePackage classified.packageNames;
}
