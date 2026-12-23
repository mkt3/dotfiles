{
  pkgs,
  lib,
  isLinux,
  isDarwin,
  isNixOS,
  isGUI,
  config,
  ...
}:
let
  enableLocalAgent = isDarwin || isNixOS || isGUI;
  disableLocalAgent = isLinux && !enableLocalAgent;
  cacheTtlSeconds = 24 * 60 * 60;
  gpgAgentUnits = [
    "gpg-agent.socket"
    "gpg-agent-ssh.socket"
    "gpg-agent-extra.socket"
    "gpg-agent-browser.socket"
    "gpg-agent.service"
  ];
in
{
  programs.gpg = {
    enable = true;
    publicKeys = [
      {
        source = ./keys/mkt3.github.gpg.asc;
        trust = "ultimate";
      }
    ];
    settings = lib.optionalAttrs disableLocalAgent {
      no-autostart = true;
    };
  };

  services.gpg-agent = lib.mkIf enableLocalAgent {
    enable = true;
    enableExtraSocket = true;
    enableScDaemon = false;
    enableSshSupport = true;
    maxCacheTtl = cacheTtlSeconds;
    maxCacheTtlSsh = cacheTtlSeconds;
    defaultCacheTtl = cacheTtlSeconds;
    defaultCacheTtlSsh = cacheTtlSeconds;
    noAllowExternalCache = true;
    pinentry.package =
      if isDarwin then
        pkgs.pinentry_mac
      else if isGUI then
        pkgs.pinentry-qt
      else
        pkgs.pinentry-curses;
  };

  programs.zsh.envExtra = lib.mkAfter ''
    # GnuPG
    # default value is ~/.gnupg. If use non-default GnuPG Home directory, need to edit all socket files.
    export GNUPGHOME="${config.home.homeDirectory}/.gnupg"
  '';

  # systemd treats a zero-byte unit file as masked, even on the first login.
  xdg.configFile = lib.mkIf disableLocalAgent (
    lib.genAttrs (map (unit: "systemd/user/${unit}") gpgAgentUnits) (_: {
      text = "";
    })
  );

  home.activation = lib.optionalAttrs disableLocalAgent {
    # sd-switch would restart active units after loading their masks.
    stopGpgAgent = lib.hm.dag.entryBetween [ "reloadSystemd" ] [ "linkGeneration" "importGpgKeys" ] ''
      if [ -x /usr/bin/systemctl ] && /usr/bin/systemctl --user show-environment >/dev/null 2>&1; then
        for unit in ${lib.escapeShellArgs gpgAgentUnits}; do
          if /usr/bin/systemctl --user is-active --quiet "$unit"; then
            run /usr/bin/systemctl --user stop "$unit"
          fi
        done
      fi
    '';
  };
}
