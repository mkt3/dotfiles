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


def toggle():
    windows = [
        win for win in request("Windows")["Windows"]
        if win["app_id"] == "dev.noctalia.luciole"
    ]
    if not windows:
        request({"Action": {"Spawn": {"command": ["luciole"]}}})
        return

    workspaces = request("Workspaces")["Workspaces"]
    current = next(ws for ws in workspaces if ws["is_focused"])
    # Prefer the local browser, then one already parked in the scratchpad.
    stash = next(ws for ws in workspaces if ws["name"] == "scratchpad")
    window = max(windows, key=lambda w: (
        w["is_focused"], w["workspace_id"] == current["id"],
        w["workspace_id"] == stash["id"], w["id"],
    ))
    hide = window["workspace_id"] == current["id"] and current != stash
    destination = stash if hide else current
    request({"Action": {"MoveWindowToWorkspace": {
        "window_id": window["id"], "reference": {"Id": destination["id"]}, "focus": False,
    }}})
    if not hide:
        request({"Action": {"FocusWindow": {"id": window["id"]}}})


if __name__ == "__main__":
    toggle()
