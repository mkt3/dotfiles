def encoded_id:
  if type == "string" then @base64 else error("expected a workspace ID string") end
  | gsub("\\+"; "-") | gsub("/"; "_") | sub("=+$"; "");

if length == 1 then .[0] else error("expected one OmniWM response") end
| .result.payload.monitors as $monitors
| if .ok == true and .result.kind == "workspace-bar"
  and ($monitors | type == "array")
  and all($monitors[]; .workspaces | type == "array") then
  [
    $monitors[].workspaces[]
    | {
        item: ($prefix + (.id | encoded_id)),
        rawName: .rawName,
        displayName: (.displayName // .rawName),
        number: .number,
        isFocused: .isFocused
      }
  ]
else
  error("unexpected OmniWM response")
end
