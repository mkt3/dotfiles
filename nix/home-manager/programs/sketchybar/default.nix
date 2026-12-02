{
  config,
  lib,
  pkgs,
  ...
}:
let
  omniwm = pkgs.callPackage ../../packages/omniwm { };
  networkPlugin = pkgs.replaceVars ./plugins/network.sh {
    # sudoers matches this profile path.
    WG_BIN = "/etc/profiles/per-user/${config.home.username}/bin/wg";
  };
  configDirectory = pkgs.runCommandLocal "sketchybar-config" { } ''
    mkdir -p "$out/plugins"
    install -m755 ${./sketchybarrc} "$out/sketchybarrc"
    install -m755 ${./colors.sh} "$out/colors.sh"
    cp -R ${./items} "$out/items"
    cp -R ${./plugins}/. "$out/plugins/"
    chmod u+w "$out/plugins"
    install -m755 ${networkPlugin} "$out/plugins/network.sh"
  '';
in
{
  programs.sketchybar = {
    enable = true;
    config = {
      source = configDirectory;
      recursive = true;
    };
    extraPackages = with pkgs; [
      coreutils
      gnugrep
      gnused
      wireguard-tools
    ];
  };

  launchd.agents.sketchybar-omniwm-watch = {
    enable = true;
    config = {
      ProgramArguments = [
        (lib.getExe' omniwm "omniwmctl")
        "watch"
        "workspace-bar"
        "--reconnect"
        "--exec"
        (lib.getExe config.programs.sketchybar.finalPackage)
        "--trigger"
        "omniwm_refresh"
        "OMNIWM_EVENT_CHANNEL=workspace-bar"
      ];
      RunAtLoad = true;
      KeepAlive = true;
      ThrottleInterval = 5;
      StandardOutPath = "/tmp/sketchybar_omniwm.log";
      StandardErrorPath = "/tmp/sketchybar_omniwm.log";
    };
  };
}
