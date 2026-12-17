import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
from run_android_acceptance import AcceptanceBlocked, PACKAGE, preflight


class PreflightTest(unittest.TestCase):
    def setUp(self):
        self.commands = []
        self.responses = {
            ('get-state',): 'device\n',
            ('shell', 'getprop', 'ro.kernel.qemu'): '1\n',
            ('shell', 'getprop', 'ro.boot.qemu'): '1\n',
            ('shell', 'getprop', 'sys.boot_completed'): '1\n',
            ('shell', 'pm', 'list', 'users'): 'Users:\n\tUserInfo{0:Owner:13} running\n',
            ('shell', 'am', 'get-current-user'): '0\n',
            ('shell', 'pm', 'list', 'packages', '-u', '--user', '0', PACKAGE): '',
        }

    def run_command(self, command):
        self.commands.append(tuple(command))
        return self.responses[tuple(command)]

    def test_fresh_emulator_passes_read_only_preflight(self):
        preflight('emulator-5554', self.run_command)
        self.assertEqual(len(self.commands), 6)
        self.assertTrue(all('clear' not in cmd and 'uninstall' not in cmd for cmd in self.commands))

    def test_physical_device_rejected_without_adb_call(self):
        with self.assertRaises(AcceptanceBlocked):
            preflight('physical123', self.run_command)
        self.assertEqual(self.commands, [])

    def test_existing_package_including_retained_data_blocked(self):
        self.responses[('shell', 'pm', 'list', 'packages', '-u', '--user', '0', PACKAGE)] = f'package:{PACKAGE}\n'
        with self.assertRaises(AcceptanceBlocked):
            preflight('emulator-5554', self.run_command)

    def test_wrong_user_blocked(self):
        self.responses[('shell', 'pm', 'list', 'users')] += '\tUserInfo{10:Work:30}\n'
        with self.assertRaises(AcceptanceBlocked):
            preflight('emulator-5554', self.run_command)

    def test_nonbooted_emulator_blocked(self):
        self.responses[('shell', 'getprop', 'sys.boot_completed')] = '0'
        with self.assertRaises(AcceptanceBlocked):
            preflight('emulator-5554', self.run_command)
