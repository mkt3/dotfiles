{
  pkgs,
  config,
  lib,
  ...
}:
let
  templateDir = "${config.xdg.dataHome}/git/git-templates/pre-commit";
in
{
  home.packages = [ pkgs.prek ];

  programs.git.settings.init.templatedir = templateDir;
  # libgit2 copies directory permissions before populating the new repository's hooks.
  home.activation.installPrekTemplate = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${lib.getExe' pkgs.coreutils "install"} -D -C -m 0755 \
      ${./git-templates/pre-commit/hooks/pre-commit} ${lib.escapeShellArg "${templateDir}/hooks/pre-commit"}
  '';
}
