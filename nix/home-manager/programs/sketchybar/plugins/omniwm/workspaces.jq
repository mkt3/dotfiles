if .ok == true and .result.kind == "workspace-bar" then
  [
    .result.payload.monitors[]?.workspaces[]?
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
