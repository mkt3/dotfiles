.[] as $workspace
| [
    $workspace.item,
    (if $bar[0].items | index($workspace.item) then "existing" else "new" end),
    ($workspace.number | tostring),
    $workspace.displayName,
    (if $workspace.isFocused then "on" else "off" end)
  ][] + "\u0000"
