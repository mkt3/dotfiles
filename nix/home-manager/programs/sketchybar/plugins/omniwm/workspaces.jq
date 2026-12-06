.result.payload.monitors as $monitors
| if .ok == true and .result.kind == "workspace-bar"
  and ($monitors | type == "array")
  and all($monitors[]; .workspaces | type == "array") then
  [
    $monitors[].workspaces[]
    | {
        item: ($prefix + (.id | gsub("[^A-Za-z0-9_-]"; "_"))),
        rawName: .rawName,
        displayName: (.displayName // .rawName),
        number: .number,
        isFocused: .isFocused
      }
  ]
else
  error("unexpected OmniWM response")
end
