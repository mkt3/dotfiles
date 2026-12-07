if length == 1 then .[0].items else null end
| if type != "array" or index($separatorItem) == null then
    error("workspace separator is unavailable")
  else
    map(select(startswith($prefix))) - [$next[0][].item]
  end
| .[]
