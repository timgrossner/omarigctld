#!/usr/bin/env python3
"""Loopback lifecycle tests for OmaRigctld helper; no radio required."""
import json
import os
import pathlib
import socket
import subprocess
import sys
import tempfile
import time
import unittest

PLUGIN = pathlib.Path(__file__).resolve().parents[1]
HELPER = PLUGIN / "bin/omarigctld"
FAKE = PLUGIN / "tests/fake_rigctld.py"

class RigctldHelperTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.state_home = pathlib.Path(self.temp.name)
        self.env = os.environ.copy()
        self.env["XDG_STATE_HOME"] = str(self.state_home)
        probe = socket.socket()
        probe.bind(("127.0.0.1", 0))
        self.port = probe.getsockname()[1]
        probe.close()
        self.fake = subprocess.Popen([sys.executable, str(FAKE), "-t", str(self.port), "-T", "127.0.0.1"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        deadline = time.monotonic() + 3
        while time.monotonic() < deadline:
            try:
                with socket.create_connection(("127.0.0.1", self.port), timeout=0.1):
                    break
            except OSError:
                time.sleep(0.03)
        else:
            self.fail("fake rigctld did not start")
        self.run_helper("set", "--model", "3070", "--device", "/dev/null", "--speed", "19200", "--port", str(self.port), "--ptt-type", "RIG", "--listen-addr", "127.0.0.1")

    def tearDown(self):
        self.fake.terminate()
        try:
            self.fake.wait(timeout=2)
        except subprocess.TimeoutExpired:
            self.fake.kill()
        self.temp.cleanup()

    def run_helper(self, *args, expected=0):
        result = subprocess.run([str(HELPER), *args], env=self.env, capture_output=True, text=True, timeout=8)
        self.assertEqual(result.returncode, expected, result.stdout + result.stderr)
        return json.loads(result.stdout)

    def test_status_reads_frequency_and_mode_from_external_service(self):
        result = self.run_helper("status")
        self.assertEqual(result["status"], "external")
        self.assertEqual(result["frequency"], "7100000")
        self.assertEqual(result["mode"], "USB")
        self.assertTrue(result["reachable"])

    def test_config_persists_with_restrictive_permissions(self):
        self.run_helper("config")
        config = self.state_home / "omarchy/plugins/omarigctld/config.json"
        self.assertTrue(config.exists())
        self.assertEqual(config.stat().st_mode & 0o777, 0o600)

    def test_rejects_invalid_port(self):
        result = self.run_helper("set", "--port", "70000", expected=1)
        self.assertIn("error", result)

    def test_refuses_to_stop_unowned_listener(self):
        self.run_helper("stop")
        self.assertIsNone(self.fake.poll())
        with socket.create_connection(("127.0.0.1", self.port), timeout=1) as conn:
            conn.sendall(b"f\n")
            self.assertEqual(conn.recv(64).strip(), b"7100000")

if __name__ == "__main__":
    unittest.main()
