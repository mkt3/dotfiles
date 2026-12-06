{
  lib,
  pkgs,
  ...
}:

let
  monitors = {
    main = "LG Electronics LG HDR 4K 0x00035468";
    sub = "PNP(CEX) CX133 0x00000001";
    builtin = "eDP-1";
  };

  afterNiriServices = [
    "fcitx5-daemon.service"
    "xremap.service"
    "kanshi.service"
    "xdg-desktop-portal-wlr.service"
  ];
  afterNiriDropIns = map (name: "systemd/user/${name}.d/after-niri.conf") afterNiriServices;

  mainOutput = {
    criteria = monitors.main;
    status = "enable";
    position = "0,0";
    mode = "3840x2160";
    scale = 1.5;
  };

  builtinOutput = {
    criteria = monitors.builtin;
    status = "enable";
    mode = "2944x1840";
    scale = 1.75;
  };

  moveWorkspacesCmd = pkgs.writeShellScript "move-lg-workspaces" ''
    status=0
    for workspace in main chat zotero; do
      if ! niri msg action move-workspace-to-monitor --reference "$workspace" ${lib.escapeShellArg monitors.main}; then
        printf 'Failed to move workspace %s to the LG monitor\n' "$workspace" >&2
        status=1
      fi
    done
    exit "$status"
  '';

in
{
  home.packages = [
    (pkgs.writeScriptBin "toggle-luciole" (
      "#!${pkgs.python3}/bin/python3\n" + builtins.readFile ./toggle-luciole.py
    ))
  ];

  xdg.configFile = {
    "niri/config.kdl".source = ./config.kdl;
  }
  // lib.genAttrs afterNiriDropIns (_: {
    text = ''
      [Unit]
      After=niri.service
    '';
  });

  services.kanshi = {
    enable = true;
    systemdTarget = "graphical-session.target";

    settings = [
      {
        profile = {
          name = "laptop-only";
          outputs = [ builtinOutput ];
        };
      }

      {
        profile = {
          name = "laptop-and-LG";
          outputs = [
            (builtinOutput // { position = "439,1440"; })
            mainOutput
          ];
          exec = "${moveWorkspacesCmd}";
        };
      }

      {
        profile = {
          name = "LG-and-CEX";
          outputs = [
            mainOutput
            {
              criteria = monitors.sub;
              status = "enable";
              position = "480,1440";
              mode = "2560x1600";
              scale = 1.25;
            }
          ];
          exec = "${moveWorkspacesCmd}";
        };
      }
    ];
  };
}
