import sys
from ipaddress import ip_address
from pathlib import Path


def address(value):
    try:
        return ip_address(value.strip().split("/")[0].split("%")[0])
    except ValueError:
        return None


def matches(path, active):
    try:
        with path.open(errors="replace") as config:
            for line in config:
                key, _, value = line.partition("#")[0].partition("=")
                if key.strip() == "Address" and any(
                    address(item) in active for item in value.split(",")
                ):
                    return True
    except OSError:
        pass
    return False


active = set()
profiles = set()
for line in sys.stdin:
    fields = line.split()
    if fields[:1] == ["profile"]:
        profiles.update(fields[1:])
    elif len(fields) >= 2 and fields[0] in ("inet", "inet6"):
        addr = address(fields[1])
        if addr is not None:
            active.add(addr)

if active:
    profiles.update(path.stem for path in map(Path, sys.argv[1:]) if matches(path, active))
print(profiles.pop() if len(profiles) == 1 else "VPN")
