{
  lib,
  pkgs,
  dotfilesPaths,
  ...
}:
{
  home.activation.macosKeyboardShortcuts = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${lib.getExe pkgs.bash} ${./_configure_shortcuts.sh}
  '';

  home.activation.macSKKDictionary = lib.hm.dag.entryAfter [ "sharedSKKDictionary" ] ''
    run ${lib.getExe pkgs.bash} ${./_copy_macskk_dictionary.sh} ${lib.escapeShellArg dotfilesPaths.skkDictionaryFile}
  '';
}
