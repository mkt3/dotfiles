{
  config,
  lib,
  llm-agents,
  pkgs,
  ...
}:
let
  configFile =
    if config.home.preferXdgDirectories then
      "${config.xdg.configHome}/codex/config.toml"
    else
      "${config.home.homeDirectory}/.codex/config.toml";
  eventNames = {
    Stop = "stop";
    PermissionRequest = "permission_request";
  };
  groups = lib.mapAttrs (_: message: {
    hooks = [ ((config.lib.agentNotify.hook "Codex" message) // { async = false; }) ];
  }) config.lib.agentNotify.messages;

  # Codex hashes the normalized group and indexes its first handler by file:event:group:handler.
  state = lib.mapAttrs' (
    event: event_name:
    let
      normalized = groups.${event} // {
        inherit event_name;
      };
    in
    lib.nameValuePair "${configFile}:${event_name}:0:0" {
      trusted_hash = "sha256:" + builtins.hashString "sha256" (builtins.toJSON normalized);
    }
  ) eventNames;
in
{
  programs.codex = {
    enable = true;
    package = llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.codex;
    # Keep Codex-managed settings while applying the values declared here.
    mutableSettings = true;
    settings = {
      features.hooks = true;
      tui.notifications = false;
      tui.theme = "nord";
      hooks = (lib.mapAttrs (_: group: [ group ]) groups) // {
        inherit state;
      };
    };
  };
}
