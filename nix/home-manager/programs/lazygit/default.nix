{ config, lib, ... }:
let
  nord = import ../nord/palette.nix;
  activeBorderStyle = [
    nord.accent
    "bold"
  ];
in
{
  programs.lazygit = {
    enable = true;
    enableZshIntegration = true;
    settings = {
      gui.theme = {
        activeBorderColor = activeBorderStyle;
        inactiveBorderColor = [ nord.muted ];
        searchingActiveBorderColor = activeBorderStyle;
        optionsTextColor = [ nord.accent ];
        selectedLineBgColor = [ nord.selection ];
        inactiveViewSelectedLineBgColor = [ nord.surface ];
        cherryPickedCommitFgColor = [ nord.accent ];
        cherryPickedCommitBgColor = [ nord.background ];
        markedBaseCommitFgColor = [ nord.textBright ];
        markedBaseCommitBgColor = [ nord.surface ];
        unstagedChangesColor = [ nord.danger ];
        defaultFgColor = [ nord.text ];
      };

      git = {
        diffRenderers = [
          {
            command = "${lib.getExe config.programs.delta.package} --paging=never --24-bit-color=auto";
            colorArg = "always";
          }
        ];
      };
    };
  };
}
