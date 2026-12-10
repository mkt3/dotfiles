def encoded_id:
  if type == "string" and length > 0 then @base64 else error("expected a non-empty workspace ID") end
  | gsub("\\+"; "-") | gsub("/"; "_") | sub("=+$"; "");

def workspace_monitors:
  if length == 1 then .[0] else error("expected one OmniWM response") end
  | .result.payload.monitors as $monitors
  | if .ok == true and .result.kind == "workspace-bar"
      and ($monitors | type == "array")
      and all($monitors[]; .workspaces | type == "array")
      and all($monitors[].workspaces[];
        (.rawName | type == "string" and length > 0)
        and (.number | . == null or (type == "number" and . == floor))
        and (.isFocused | type == "boolean"))
    then $monitors
    else error("unexpected OmniWM response")
    end;

workspace_monitors
| [
    .[].workspaces[]
    | {
        item: ($prefix + (.id | encoded_id)),
        rawName: .rawName,
        displayName: (.displayName // .rawName),
        number: .number,
        isFocused: .isFocused
      }
  ]
| if (unique_by(.item) | length) == length then .
  else error("duplicate OmniWM workspace ID")
  end
