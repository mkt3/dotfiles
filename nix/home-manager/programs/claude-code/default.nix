{
  claudeConfigDir,
  config,
  lib,
  llm-agents,
  pkgs,
  ...
}:
let
  notificationMarker = " # mkt3-dotfiles:claude-code-notification";
  managedSettings = (pkgs.formats.json { }).generate "claude-code-settings.json" {
    inherit notificationMarker;
    attribution = {
      commit = "";
      pr = "";
    };
    env.CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC = "1";
    notifications = lib.mapAttrs (
      _: message:
      let
        hook = config.lib.agentNotify.hook "Claude Code" message;
      in
      {
        hooks = [
          (hook // { command = hook.command + notificationMarker; })
        ];
      }
    ) config.lib.agentNotify.messages;
  };
in
{
  programs.claude-code = {
    enable = true;
    package = llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-code;
    configDir = claudeConfigDir;
  };

  # Replace managed notifications while keeping other hooks in their existing order.
  home.activation.claudeCodeNotifyConfig = lib.hm.dag.entryAfter [ "linkGeneration" ] (
    lib.hm.generators.mkImpureConfigMerger {
      inherit pkgs;
      path = "${config.programs.claude-code.configDir}/settings.json";
      staticSettings = managedSettings;
      format = "json";
      empty = "{}";
      mode = "600";
      jqOperation = builtins.readFile ./merge-settings.jq;
    }
  );
}
