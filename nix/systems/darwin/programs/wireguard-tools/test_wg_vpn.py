import io
import stat
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import wg_vpn


class ProfilesTest(unittest.TestCase):
    def test_register_reads_user_config_before_requesting_authentication(self):
        with tempfile.TemporaryDirectory() as tmp:
            source = Path(tmp) / "office.conf"
            source.write_bytes(b"[Interface]\nAddress = 192.0.2.1/32\n")
            received = []

            def authenticate(command, *, stdin, check):
                received.append((command, stdin.read()))

            with patch("wg_vpn.subprocess.run", authenticate):
                wg_vpn.run(["register", str(source)])

            self.assertEqual(
                received,
                [
                    (
                        [
                            "/usr/bin/sudo",
                            "-k",
                            "--",
                            Path(wg_vpn.__file__).resolve(),
                            "install",
                            "office",
                        ],
                        source.read_bytes(),
                    )
                ],
            )

    def test_switch_accepts_only_a_single_registered_name(self):
        for args in (
            ["up", "../other"],
            ["down", "/tmp/office.conf"],
            ["up", "office", "extra"],
            ["up other"],
            ["install", ".."],
        ):
            with self.subTest(args=args), self.assertRaises(SystemExit):
                wg_vpn.run(args)

    def test_failed_update_preserves_private_registered_copy(self):
        with tempfile.TemporaryDirectory() as tmp, patch.object(wg_vpn, "PROFILES", Path(tmp)):
            target = Path(tmp) / "office.conf"
            original = b"[Interface]\nAddress = 192.0.2.1/32\n"
            with (
                patch.object(wg_vpn, "active_interfaces", return_value={}),
                patch("sys.stdin", io.TextIOWrapper(io.BytesIO(original))),
            ):
                wg_vpn.install_profile(target)
            self.assertEqual(stat.S_IMODE(target.stat().st_mode), 0o600)
            for data, active in ((b"incomplete", {}), (b"[Interface]\n", {"utun7": ["office"]})):
                with (
                    self.subTest(data=data),
                    patch.object(wg_vpn, "active_interfaces", return_value=active),
                    patch("sys.stdin", io.TextIOWrapper(io.BytesIO(data))),
                    self.assertRaises(SystemExit),
                ):
                    wg_vpn.install_profile(target)
                self.assertEqual(target.read_bytes(), original)


if __name__ == "__main__":
    unittest.main()
