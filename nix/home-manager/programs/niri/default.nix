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

  workspaceKeys = [
    { key = "m"; workspace = "main"; }
    { key = "Comma"; workspace = "chat"; }
    { key = "Period"; workspace = "zotero"; }
    { key = "Slash"; workspace = "emacs"; }
    { key = "Backslash"; workspace = "tmp"; }
  ];
  workspaceBinds = modifiers: action: lib.concatMapStringsSep "\n" (
    { key, workspace }: "  ${modifiers}+${key} { ${action} ${builtins.toJSON workspace}; }"
  ) workspaceKeys;

  mainOutput = {
    criteria = monitors.main;
    status = "enable";
    position = "0,0";
    mode = "3840x2160";
    scale = 1.5;
  };

  subOutput = {
    criteria = monitors.sub;
    status = "enable";
    position = "480,1440";
    mode = "2560x1600";
    scale = 1.25;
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

  lgProfile = name: outputs: {
    profile = {
      inherit name outputs;
      exec = "${moveWorkspacesCmd}";
    };
  };
in
{
  home.packages = [
    (pkgs.writeScriptBin "toggle-luciole" (
      "#!${pkgs.python3}/bin/python3\n" + builtins.readFile ./toggle-luciole.py
    ))
  ];

  xdg.configFile = {
    "niri/config.kdl".text = builtins.replaceStrings
      [ "@focusWorkspaceBinds@" "@moveWorkspaceBinds@" ]
      [
        (workspaceBinds "Mod" "focus-workspace")
        (workspaceBinds "Mod+Shift" "move-column-to-workspace")
      ]
      (builtins.readFile ./config.kdl);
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

      (lgProfile "laptop-and-LG" [
        (builtinOutput // { position = "439,1440"; })
        mainOutput
      ])

      (lgProfile "LG-and-CEX" [
        mainOutput
        subOutput
      ])
    ];
  };
}
