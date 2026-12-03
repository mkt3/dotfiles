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

  recollHelperPath =
    if isDarwin then
      "recollhelperpath = ${config.home.profileDirectory}/bin:/run/current-system/sw/bin:/opt/homebrew/bin"
    else
      "";

  recoll = pkgs.recoll.overrideAttrs (old: {
    qtWrapperArgs = old.qtWrapperArgs ++ [
      "--prefix"
      "PYTHONPATH"
      ":"
      "${placeholder "out"}/${pkgs.python3.sitePackages}"
    ];
  });
in
{
  home.packages = [ recoll ];

  xdg.configFile."recoll/recoll.conf" = {
    text = ''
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
    export RECOLL_DATADIR="${recoll}/share/recoll"
  '';
}
