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
