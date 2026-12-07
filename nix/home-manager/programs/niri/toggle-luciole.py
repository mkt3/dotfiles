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


def query(name):
    return request(name)[name]


def send_action(name, **params):
    request({"Action": {name: params}})


def select_window(windows, current_id, stash_id):
    return max(windows, key=lambda window: (
        window["is_focused"],
        window["workspace_id"] == current_id,
        window["workspace_id"] == stash_id,
        window["id"],
    ))


def destination_for_window(workspace_id, current_id, stash_id):
    if workspace_id == current_id and current_id != stash_id:
        return stash_id, False
    return current_id, True


def toggle():
    windows = [
        win for win in query("Windows")
        if win["app_id"] == "dev.noctalia.luciole"
    ]
    if not windows:
        send_action("Spawn", command=["luciole"])
        return

    workspaces = query("Workspaces")
    current_id = next(ws["id"] for ws in workspaces if ws["is_focused"])
    stash_id = next(ws["id"] for ws in workspaces if ws["name"] == "scratchpad")
    window = select_window(windows, current_id, stash_id)
    destination_id, should_focus = destination_for_window(window["workspace_id"], current_id, stash_id)
    send_action(
        "MoveWindowToWorkspace",
        window_id=window["id"],
        reference={"Id": destination_id},
        focus=False,
    )
    if should_focus:
        send_action("FocusWindow", id=window["id"])


if __name__ == "__main__":
    toggle()
