{
  config,
  lib,
  llm-agents,
  pkgs,
  ...
}:
let
  notifyPath = "${config.home.homeDirectory}/.local/bin/notify.sh";
  notifyCommand =
    executable: message: "${executable} 'Claude Code' '${message}' >/dev/null 2>&1 || true";
  managedSettings = (pkgs.formats.json { }).generate "claude-code-settings.json" {
    attribution = {
      commit = "";
      pr = "";
    };
    env.CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC = "1";
    notifications =
      lib.mapAttrs
        (_: message: {
          legacyCommand = notifyCommand "~/.local/bin/notify.sh" message;
          group.hooks = [
            {
              type = "command";
              command = notifyCommand (lib.escapeShellArg notifyPath) message;
              timeout = 5;
            }
          ];
        })
        {
          Stop = "turn complete";
          PermissionRequest = "approval required";
        };
  };
in
{
  programs.claude-code = {
    enable = true;
    package = llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-code;
    configDir = "${config.xdg.configHome}/claude";
  };

  # Keep other hooks on the same event when adding the managed notifications.
  home.activation.claudeCodeNotifyConfig = lib.hm.dag.entryAfter [ "linkGeneration" ] (
    lib.hm.generators.mkImpureConfigMerger {
      inherit pkgs;
      path = "${config.programs.claude-code.configDir}/settings.json";
      staticSettings = managedSettings;
      format = "json";
      empty = "{}";
      mode = "600";
      jqOperation = ''
        def add_notification($notification):
          map(
            if any(.hooks[]?; .command == $notification.legacyCommand) then
              .hooks |= map(select(.command != $notification.legacyCommand))
              | select(.hooks | length > 0)
            else
              .
            end
          ) + [$notification.group] | unique;

        $dynamic
        | .env += $static.env
        | if .attribution != false then .attribution += $static.attribution else . end
        | reduce ($static.notifications | to_entries[]) as $entry (
            .;
            .hooks[$entry.key] |= ((. // []) | add_notification($entry.value))
          )
      '';
    }
  );
}
