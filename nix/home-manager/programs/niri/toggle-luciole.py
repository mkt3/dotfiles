import json
import os
import socket


def request(message):
    with socket.socket(socket.AF_UNIX) as connection:
        connection.connect(os.environ["NIRI_SOCKET"])
        connection.sendall(json.dumps(message).encode() + b"\n")
        with connection.makefile("rb") as stream:
            reply = json.loads(stream.readline())
    if "Err" in reply:
        raise RuntimeError(reply["Err"])
    return reply["Ok"]


def send_action(name, **params):
    request({"Action": {name: params}})


def toggle():
    windows = [
        win for win in request("Windows")["Windows"]
        if win["app_id"] == "dev.noctalia.luciole"
    ]
    if not windows:
        send_action("Spawn", command=["luciole"])
        return

    workspaces = request("Workspaces")["Workspaces"]
    current_id = next(ws["id"] for ws in workspaces if ws["is_focused"])
    stash_id = next(ws["id"] for ws in workspaces if ws["name"] == "scratchpad")
    # Prefer the local browser, then one already parked in the scratchpad.
    window = max(windows, key=lambda w: (
        w["is_focused"], w["workspace_id"] == current_id,
        w["workspace_id"] == stash_id, w["id"],
    ))
    hide = window["workspace_id"] == current_id and current_id != stash_id
    destination_id = stash_id if hide else current_id
    send_action(
        "MoveWindowToWorkspace",
        window_id=window["id"],
        reference={"Id": destination_id},
        focus=False,
    )
    if not hide:
        send_action("FocusWindow", id=window["id"])


if __name__ == "__main__":
    toggle()
