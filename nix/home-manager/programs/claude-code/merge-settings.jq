def managed_notification:
  .command as $command
  | .type == "command" and ($command | type == "string")
    and ($command | endswith($static.notificationMarker));

def remove_managed_notifications:
  map(
    if any(.hooks[]?; managed_notification) then
      .hooks |= map(select(managed_notification | not))
      | select(.hooks | length > 0)
    else
      .
    end
  );

$dynamic
| .env += $static.env
| if .attribution != false then .attribution += $static.attribution else . end
| .hooks |= ((. // {}) | map_values(
    if length > 0 then remove_managed_notifications | select(length > 0) else . end
  ))
| reduce ($static.notifications | to_entries[]) as $entry (
    .;
    .hooks[$entry.key] += [$entry.value]
  )
