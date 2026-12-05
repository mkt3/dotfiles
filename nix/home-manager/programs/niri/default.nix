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

  moveWorkspacesCmd =
    let
      workspaces = [
        "main"
        "chat"
        "zotero"
      ];
      move = ws: "niri msg action move-workspace-to-monitor --reference \"${ws}\" \"${monitors.main}\"";
    in
    builtins.concatStringsSep "; " (map move workspaces) + ";";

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
          outputs = [
            {
              criteria = monitors.builtin;
              status = "enable";
              mode = "2944x1840";
              scale = 1.75;
            }
          ];
        };
      }

      {
        profile = {
          name = "laptop-and-LG";
          outputs = [
            {
              criteria = monitors.builtin;
              status = "enable";
              position = "360,1440";
              mode = "2944x1840";
              scale = 1.6;
            }
            mainOutput
          ];
          exec = moveWorkspacesCmd;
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
          exec = moveWorkspacesCmd;
        };
      }
    ];
  };
}
