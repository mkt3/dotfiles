def workspace_commands($items):
  .item as $item
  | (if .isFocused then "on" else "off" end) as $focused
  | (if $items | index($item) then empty else "--add", "item", $item, "left" end),
    "--move", $item, "before", $separatorItem,
    "--set", $item, "background.color=\($color)", "background.corner_radius=5",
    "background.height=20", "click_script=\($clickScript)",
    "icon=\(.number // "")", "label=\(.displayName // "")",
    "background.drawing=\($focused)", "icon.highlight=\($focused)", "label.highlight=\($focused)";

(if length == 1 then .[0].items else null end) as $items
| if ($items | type) != "array" or ($items | index($separatorItem)) == null then
    error("workspace separator is unavailable")
  else
    (($items | map(select(startswith($prefix)))) - [$next[0][].item]) as $obsolete
    | ($obsolete[] | "--remove", .),
      ($next[0][] | workspace_commands($items)),
      "--query", "bar"
  end
| . + "\u0000"
