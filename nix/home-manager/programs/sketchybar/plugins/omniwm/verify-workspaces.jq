(if length == 1 then .[0].items else null end) as $items
| [$next[0][].item] as $expected
| ($items | index("workspace_separator")) as $separator
| $separator != null
  and ([$items[] | select(startswith($prefix))] == $expected)
  and ($items[($separator - ($expected | length)):$separator] == $expected)
