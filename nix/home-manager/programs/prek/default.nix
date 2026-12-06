{
  pkgs,
  config,
  lib,
  ...
}:
let
  templateDir = "${config.xdg.dataHome}/git/git-templates/pre-commit";
  hook = pkgs.replaceVars ./git-templates/pre-commit/hooks/pre-commit {
    PREK = lib.escapeShellArg "${config.home.profileDirectory}/bin/prek";
  };
in
{
  home.packages = [ pkgs.prek ];

  programs.git.settings.init.templatedir = templateDir;
  # libgit2 copies directory permissions before populating the new repository's hooks.
  home.activation.installPrekTemplate = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${lib.getExe' pkgs.coreutils "install"} -D -C -m 0755 \
      ${hook} ${lib.escapeShellArg "${templateDir}/hooks/pre-commit"}
  '';
}
