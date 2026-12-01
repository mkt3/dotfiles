{ pkgs, config, ... }:
let
  templateDir = "git/git-templates/pre-commit";
in
{
  home.packages = [ pkgs.prek ];

  programs.git.settings.init.templatedir = "${config.xdg.configHome}/${templateDir}";
  xdg.configFile."${templateDir}".source = ./git-templates/pre-commit;
}
