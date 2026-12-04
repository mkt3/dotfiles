{
  config,
  lib,
  llm-agents,
  pkgs,
  ...
}:
let
  notifyPath = "${config.home.homeDirectory}/.local/bin/notify.sh";
  # Unmarked hooks from older configurations are matched by their original text.
  legacyMessages = {
    Stop = "turn complete";
    PermissionRequest = "approval required";
  };
  legacyNotifyCommand =
    executable: message: "${executable} 'Claude Code' '${message}' >/dev/null 2>&1 || true";
  notificationMarker = " # mkt3-dotfiles:claude-code-notification";
  managedSettings = (pkgs.formats.json { }).generate "claude-code-settings.json" {
    inherit notificationMarker;
    attribution = {
      commit = "";
      pr = "";
    };
    env.CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC = "1";
    notifications = lib.mapAttrs (
      event: message:
      let
        command = config.lib.agentNotify.command "Claude Code" message;
      in
      {
        legacyCommands = lib.optionals (builtins.hasAttr event legacyMessages) [
          (legacyNotifyCommand "~/.local/bin/notify.sh" legacyMessages.${event})
          (legacyNotifyCommand (lib.escapeShellArg notifyPath) legacyMessages.${event})
        ];
        group.hooks = [
          {
            type = "command";
            command = command + notificationMarker;
            timeout = 5;
          }
        ];
      }
    ) config.lib.agentNotify.messages;
  };
in
{
  programs.claude-code = {
    enable = true;
    package = llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-code;
    configDir = "${config.xdg.configHome}/claude";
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
      jqOperation = ''
        def managed_notification($notification):
          .command as $command
          | .type == "command" and ($command | type == "string")
            and (
              any($notification.legacyCommands[]; . == $command)
              or ($command | endswith($static.notificationMarker))
            );

        def replace_notification($notification):
          map(
            if any(.hooks[]?; managed_notification($notification)) then
              .hooks |= map(select(managed_notification($notification) | not))
              | select(.hooks | length > 0)
            else
              .
            end
          ) + [$notification.group];

        $dynamic
        | .env += $static.env
        | if .attribution != false then .attribution += $static.attribution else . end
        | .hooks |= (. // {})
        | reduce ($static.notifications | to_entries[]) as $entry (
            .;
            .hooks[$entry.key] |= ((. // []) | replace_notification($entry.value))
          )
      '';
    }
  );
}
