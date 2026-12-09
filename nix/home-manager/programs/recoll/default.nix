{
  config,
  pkgs,
  lib,
  isDarwin,
  dotfilesPaths,
  ...
}:

let
  inherit (dotfilesPaths) dataDir orgDir;
  cacheDir = "${config.xdg.cacheHome}/recoll";

  recollHelperPath =
    lib.optionalString isDarwin
      "recollhelperpath = ${config.home.profileDirectory}/bin:/run/current-system/sw/bin:/opt/homebrew/bin";
in
{
  home.packages = [ pkgs.recoll ];
  home.activation.createRecollCache = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p -- ${lib.escapeShellArg cacheDir}
  '';

  xdg.configFile."recoll/recoll.conf" = {
    text = ''
      cachedir = ${cacheDir}
      topdirs = ${dataDir}/book ${orgDir} ${dataDir}/documents ${dataDir}/zotero
      ${recollHelperPath}
      noContentSuffixes+ = .bib .zip .iso .img
      underscoreasletter = true
      backslashasletter = true
      orgmodesubdocs = true
      indexallfilenames = true
      indexStoreDocText = true
      idxabsmlen = 2000
    '';
  };

  programs.zsh.envExtra = lib.mkAfter ''
    # recoll
    export RECOLL_CONFDIR="${config.xdg.configHome}/recoll"
    export RECOLL_DATADIR="${pkgs.recoll}/share/recoll"
  '';
}
