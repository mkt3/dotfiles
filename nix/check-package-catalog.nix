let
  catalogFile = ../packages.toml;
  catalog = builtins.fromTOML (builtins.readFile catalogFile);
  platforms = [
    "ubuntu"
    "nixos"
    "darwin"
  ];
  sources = [ "common" "linux" ] ++ platforms;
  allowedGroupKeys = [ "type" ] ++ sources;
  allowedTypes = [
    "basic"
    "dev"
    "gui"
  ];
  moduleMethods = [
    "nix"
    "nix-hm"
  ];
  darwinMethods = [
    "brew"
    "cask"
    "mas"
  ];
  allowedMethods = moduleMethods ++ [ "apt" ] ++ darwinMethods;
  allowedEntryKeys = [
    "name"
    "method"
    "kind"
    "id"
  ];
  allowedKinds = [
    "package"
    "module"
  ];

  inherit (builtins) elem;
  ensure = condition: message: if condition then true else throw "packages.toml: ${message}";
  unknownKeys =
    allowed: value: builtins.filter (key: !elem key allowed) (builtins.attrNames value);

  checkEntry =
    groupName: source: entry:
    if !builtins.isAttrs entry then
      throw "packages.toml: ${groupName}.${source} entries must be attribute sets"
    else
      let
        label = "${groupName}.${source}";
        method = entry.method or null;
        kind = entry.kind or null;
        name = if entry ? name && builtins.isString entry.name then entry.name else "<unknown>";
        methodName = if builtins.isString method then method else "<invalid>";
        extraKeys = unknownKeys allowedEntryKeys entry;
      in
      builtins.deepSeq [
        (ensure (
          extraKeys == [ ]
        ) "${label} contains unknown entry keys: ${builtins.concatStringsSep ", " extraKeys}")
        (ensure (
          entry ? name && builtins.isString entry.name && entry.name != ""
        ) "${label} entry must have a non-empty string name")
        (ensure (elem method allowedMethods) "${label} entry '${name}' has an unsupported method")
        (ensure (elem kind allowedKinds) "${label} entry '${name}' must have kind 'package' or 'module'")
        (ensure (
          kind != "module" || elem method moduleMethods
        ) "${label} entry '${name}' uses kind 'module' with unsupported method ${methodName}")
        (ensure (method != "apt" || source == "ubuntu") "${label} entry '${name}' uses apt outside ubuntu")
        (ensure (
          !(elem method darwinMethods) || source == "darwin"
        ) "${label} entry '${name}' uses ${methodName} outside darwin")
        (ensure (
          method != "mas" || (entry ? id && builtins.isInt entry.id && entry.id > 0)
        ) "${label} mas entry '${name}' must have a positive integer id")
        (ensure (method == "mas" || !(entry ? id)) "${label} non-mas entry '${name}' must not have an id")
      ] true;

  checkGroup =
    groupName: group:
    let
      extraKeys = unknownKeys allowedGroupKeys group;
      entries = map (
        source:
        let
          sourceEntries = group.${source} or [ ];
        in
        if builtins.isList sourceEntries then
          map (checkEntry groupName source) sourceEntries
        else
          throw "packages.toml: ${groupName}.${source} must be a list"
      ) sources;
    in
    builtins.deepSeq (
      [
        (ensure (builtins.isAttrs group) "group '${groupName}' must be a table")
        (ensure (
          extraKeys == [ ]
        ) "group '${groupName}' contains unknown keys: ${builtins.concatStringsSep ", " extraKeys}")
        (ensure (
          group ? type && elem group.type allowedTypes
        ) "group '${groupName}' has an unsupported or missing type")
      ]
      ++ entries
    ) true;

  groupChecks = builtins.mapAttrs checkGroup catalog;

  checkUniqueNames =
    label: names:
    let
      byName = builtins.groupBy (name: name) names;
      duplicates = builtins.filter (name: builtins.length byName.${name} > 1) (builtins.attrNames byName);
    in
    ensure (duplicates == [ ]) "${label} contains duplicate packages: ${builtins.concatStringsSep ", " duplicates}";

  programsDirFor =
    os: method:
    if method == "nix-hm" || os == "ubuntu" then
      ./home-manager/programs
    else if os == "nixos" then
      ./systems/nixos/programs
    else
      ./systems/darwin/programs;

  selectedCatalog =
    os: method:
    import ./package-catalog.nix {
      inherit catalogFile os method;
      isDev = true;
      isGUI = true;
    };

  selectionChecks =
    builtins.concatMap
      (
        os:
        map (
          method:
          let
            selected = selectedCatalog os method;
            classifiedNames =
              if elem method moduleMethods then
                import ./classify-nix-entries.nix {
                  inherit (selected) entries;
                  programsDir = programsDirFor os method;
                }
              else
                [ ];
          in
          builtins.deepSeq classifiedNames (checkUniqueNames "${os}/${method}" selected.names)
        ) allowedMethods
      )
      platforms;

  ubuntuHomeCheck = checkUniqueNames "ubuntu/nix+nix-hm" (
    (selectedCatalog "ubuntu" "nix").names ++ (selectedCatalog "ubuntu" "nix-hm").names
  );

  masIdChecks = builtins.mapAttrs (
    id: entries:
    ensure (builtins.length entries == 1)
      "duplicate Mac App Store ID ${id}: ${builtins.concatStringsSep ", " (map (entry: entry.name) entries)}"
  ) (builtins.groupBy (entry: toString entry.id) (selectedCatalog "darwin" "mas").entries);
in
builtins.deepSeq [ groupChecks selectionChecks ubuntuHomeCheck masIdChecks ] "package catalog is valid\n"
