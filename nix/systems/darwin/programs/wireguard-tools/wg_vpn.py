#!@python@ -I
import fcntl
import os
import re
import stat
import subprocess
import sys
import tempfile
from base64 import b64decode, b64encode
from binascii import Error as Base64Error
from ipaddress import ip_interface
from pathlib import Path

PROFILES = Path("/etc/wg-vpn")
RUNTIME = Path("/var/run/wireguard")
WG_BIN = Path("@wgBin@")
ROOT_ENV = {"HOME": "/var/root", "PATH": "@wgBin@:/usr/bin:/bin:/usr/sbin:/sbin", "LC_ALL": "C"}
NAME = re.compile(r"[A-Za-z0-9_=+.-]{1,15}")
USAGE = "wg-vpn register FILE.conf | list | up NAME | down NAME | interfaces"


def valid_name(name):
    return NAME.fullmatch(name) and name not in (".", "..")


def active_interfaces():
    result = subprocess.run(
        [WG_BIN / "wg", "show", "interfaces"],
        env=ROOT_ENV,
        check=True,
        stdout=subprocess.PIPE,
        text=True,
    )
    active = {iface: [] for iface in result.stdout.split()}
    # Darwin wg-quick associates a profile with a utun via its .name file.
    # As in wg-quick, disregard stale mappings when a utun number is reused.
    if active:
        for mapping in RUNTIME.glob("*.name"):
            if not valid_name(mapping.stem):
                continue
            try:
                iface = mapping.read_text().strip()
                if iface in active:
                    sock = (RUNTIME / (iface + ".sock")).stat()
                    if (
                        stat.S_ISSOCK(sock.st_mode)
                        and abs(int(sock.st_mtime) - int(mapping.stat().st_mtime)) < 2
                    ):
                        active[iface].append(mapping.stem)
            except FileNotFoundError:
                continue
    return active


def registered(path):
    info = path.lstat()
    return stat.S_ISREG(info.st_mode) and info.st_uid == 0 and not info.st_mode & 0o077


def validate_profile(data):
    section = b""
    has_interface = False
    for number, raw in enumerate(data.splitlines(), 1):
        line = raw.partition(b"#")[0].strip()
        if line.startswith(b"["):
            section = line.lower()
            if section == b"[interface]":
                has_interface = True
            continue
        field, _, value = line.partition(b"=")
        key = field.strip().lower()
        value = value.strip()
        if key in (b"privatekey", b"publickey", b"presharedkey"):
            try:
                decoded = b64decode(value, validate=True)
            except Base64Error:
                decoded = b""
            if len(decoded) != 32 or b64encode(decoded) != value:
                raise SystemExit(f"Invalid {field.strip().decode('ascii')} on line {number}")
        elif section == b"[interface]" and key == b"address":
            try:
                addresses = value.decode("ascii").replace(",", " ").split()
                if not addresses:
                    raise ValueError
                for address in addresses:
                    ip_interface(address)
            except ValueError:
                raise SystemExit(f"Invalid Address on line {number}") from None
    if not has_interface:
        raise SystemExit("Missing [Interface] section")


def install_profile(path):
    data = sys.stdin.buffer.read()
    validate_profile(data)
    if any(path.stem in names for names in active_interfaces().values()):
        raise SystemExit("Disconnect this profile before updating it")
    with tempfile.TemporaryDirectory(dir=PROFILES) as staging:
        staged = Path(staging) / path.name
        staged.write_bytes(data)
        staged.chmod(0o600)
        staged.replace(path)


def run(args):
    if args in (["--help"], ["-h"]):
        print(USAGE)
        print(
            "\nExample: wg-vpn register ./office.conf\n"
            "Registration requires authentication and copies the profile to /etc/wg-vpn.\n"
            "Use 'wg-vpn up office' and 'wg-vpn down office' without a password.\n"
            "After editing the source, disconnect and register it again."
        )
        return
    if len(args) == 2 and args[0] == "register":
        source = Path(args[1])
        if source.suffix != ".conf" or not valid_name(source.stem) or not source.is_file():
            raise SystemExit("Expected a WireGuard profile file named NAME.conf")
        # Open as the caller. Only the authenticated operation below may install it.
        with source.open("rb") as config:
            subprocess.run(
                ["/usr/bin/sudo", "-k", "--", Path(__file__).resolve(), "install", source.stem],
                stdin=config,
                check=True,
            )
        print(f"Registered {source.stem}")
        return

    named_action = len(args) == 2 and args[0] in ("install", "up", "down") and valid_name(args[1])
    if not named_action and args not in (["list"], ["interfaces"]):
        raise SystemExit(USAGE)
    action = args[0]

    if os.geteuid() != 0:
        if action == "install":
            raise SystemExit("Use wg-vpn register FILE.conf")
        sudo = ["/usr/bin/sudo", "-n", "--", str(Path(__file__).resolve()), *args]
        if action in ("up", "down"):
            subprocess.run(sudo, check=True)
            # Notify the caller's bar after the privileged operation releases its lock.
            try:
                subprocess.run(
                    ["@sketchybar@", "--trigger", "vpn_changed"],
                    stderr=subprocess.DEVNULL, stdout=subprocess.DEVNULL, timeout=2,
                )
            except (OSError, subprocess.TimeoutExpired):
                pass
            return
        os.execv(sudo[0], sudo)

    os.chdir("/")
    os.umask(0o077)
    if action == "interfaces":
        for iface, names in active_interfaces().items():
            print(iface, *names, sep="\t")
        return
    if action == "install":
        PROFILES.mkdir(mode=0o700, exist_ok=True)
    elif action == "list" and not PROFILES.exists():
        return
    info = PROFILES.lstat()
    if not stat.S_ISDIR(info.st_mode) or info.st_uid != 0 or info.st_mode & 0o077:
        raise SystemExit(f"{PROFILES} must be a root-owned private directory")

    if action == "list":
        for path in sorted(PROFILES.glob("*.conf")):
            if valid_name(path.stem) and registered(path):
                print(path.stem)
        return

    path = PROFILES / (args[1] + ".conf")
    lock = os.open(PROFILES, os.O_RDONLY)
    try:
        fcntl.flock(lock, fcntl.LOCK_EX)
        # Use the registered spelling on case-insensitive macOS volumes.
        if path.exists() and not path.is_symlink():
            path = next(
                (
                    p
                    for p in PROFILES.glob("*.conf")
                    if p.name.casefold() == path.name.casefold() and p.samefile(path)
                ),
                path,
            )
        if action == "install":
            install_profile(path)
        elif registered(path):
            subprocess.run([WG_BIN / "wg-quick", action, path], env=ROOT_ENV, check=True)
        else:
            raise SystemExit(f"Expected a private, root-owned profile: {path}")
    finally:
        os.close(lock)


if __name__ == "__main__":
    try:
        run(sys.argv[1:])
    except subprocess.CalledProcessError as error:
        sys.exit(error.returncode or 1)
    except OSError as error:
        sys.exit(str(error))
