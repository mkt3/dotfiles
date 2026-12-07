{ entries, programsDir }:
let
  moduleEntries = builtins.filter (entry: entry.kind == "module") entries;
  packageEntries = builtins.filter (entry: entry.kind == "package") entries;
  moduleName =
    entry:
    if builtins.pathExists (programsDir + "/${entry.name}/default.nix") then
      entry.name
    else
      throw "module '${entry.name}' for ${entry.method} is missing ${entry.name}/default.nix";
  packageName =
    entry:
    if builtins.pathExists (programsDir + "/${entry.name}") then
      throw "package '${entry.name}' for ${entry.method} conflicts with a module of the same name"
    else
      entry.name;
in
{
  moduleNames = map moduleName moduleEntries;
  packageNames = map packageName packageEntries;
}
