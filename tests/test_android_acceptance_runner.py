import hashlib
import os
import sys
from tempfile import TemporaryDirectory
import unittest
from pathlib import Path
from unittest.mock import Mock, patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import run_android_acceptance as runner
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

    def test_preflight_only_never_invokes_flutter_or_install(self):
        def read_only_adb(command, **kwargs):
            self.assertEqual(command[:3], [sys.executable, '-s', 'emulator-5554'])
            return Mock(stdout=self.run_command(command[3:]), stderr='')

        with (
            patch.object(runner.shutil, 'which', return_value=sys.executable) as which,
            patch.object(runner.subprocess, 'run', side_effect=read_only_adb),
            patch('builtins.print'),
        ):
            self.assertEqual(runner.main([
                '--device', 'emulator-5554', '--disposable-emulator', '--preflight-only',
            ]), 0)
        which.assert_called_once_with('adb')
        self.assertEqual(len(self.commands), 6)

    def test_preflight_uses_explicit_sdk_adb_and_matching_apk(self):
        with TemporaryDirectory() as temp:
            adb = Path(temp) / 'SDK platform-tools' / 'adb.exe'
            adb.parent.mkdir()
            adb.touch()
            apk = Path(temp) / 'normal debug.apk'
            data = b'synthetic artifact bytes'
            apk.write_bytes(data)

            def read_only_adb(command, **kwargs):
                self.assertEqual(command[:3], [str(adb), '-s', 'emulator-5554'])
                return Mock(stdout=self.run_command(command[3:]), stderr='')

            with (
                patch.object(runner.shutil, 'which', return_value=sys.executable) as which,
                patch.object(runner.subprocess, 'run', side_effect=read_only_adb),
                patch('builtins.print'),
            ):
                self.assertEqual(runner.main([
                    '--device', 'emulator-5554', '--disposable-emulator', '--preflight-only',
                    '--adb', str(adb), '--apk', str(apk),
                    '--apk-sha256', hashlib.sha256(data).hexdigest().upper(),
                ]), 0)
            which.assert_not_called()
            self.assertEqual(len(self.commands), 6)

    def test_bare_explicit_adb_uses_the_checked_file_not_path_search(self):
        with TemporaryDirectory() as temp:
            old_cwd = Path.cwd()
            executable = Path(temp).resolve() / 'adb'
            executable.touch()

            def read_only_adb(command, **kwargs):
                self.assertEqual(
                    command[:3], [str(executable), '-s', 'emulator-5554'],
                )
                return Mock(stdout=self.run_command(command[3:]), stderr='')

            try:
                os.chdir(executable.parent)
                with (
                    patch.object(runner.shutil, 'which') as which,
                    patch.object(runner.subprocess, 'run', side_effect=read_only_adb),
                    patch('builtins.print'),
                ):
                    self.assertEqual(runner.main([
                        '--device', 'emulator-5554', '--disposable-emulator',
                        '--preflight-only', '--adb', executable.name,
                    ]), 0)
                which.assert_not_called()
                self.assertEqual(len(self.commands), 6)
            finally:
                os.chdir(old_cwd)

    def test_flutter_launch_failure_reports_a_blocked_check(self):
        def simulate_launch(command, **kwargs):
            if command[1] == '-s':
                return Mock(stdout=self.run_command(command[3:]), stderr='')
            if command[1] == '--no-version-check':
                return Mock(stdout='{}')
            self.assertEqual(command[1], 'test')
            raise FileNotFoundError('synthetic Flutter launcher failure')

        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        adb = Path(temp.name) / 'platform-tools' / ('adb.exe' if os.name == 'nt' else 'adb')
        adb.parent.mkdir()
        adb.touch()

        with (
            patch.object(runner.shutil, 'which', return_value=sys.executable),
            patch.object(runner.subprocess, 'run', side_effect=simulate_launch),
            patch('builtins.print') as report,
        ):
            self.assertEqual(runner.main([
                '--device', 'emulator-5554', '--disposable-emulator', '--adb', str(adb),
            ]), 2)
        self.assertIn('Could not start Flutter integration tests', report.call_args.args[0])
        self.assertEqual(len(self.commands), 6)

    def test_flutter_test_exit_code_is_preserved(self):
        def simulate_launch(command, **kwargs):
            if command[1] == '-s':
                return Mock(stdout=self.run_command(command[3:]), stderr='')
            if command[1] == '--no-version-check':
                return Mock(stdout='{}')
            self.assertEqual(command[1], 'test')
            self.assertEqual(kwargs['env']['ANDROID_HOME'], str(adb.parent.parent.resolve()))
            return Mock(returncode=1)

        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        adb = Path(temp.name) / 'platform-tools' / ('adb.exe' if os.name == 'nt' else 'adb')
        adb.parent.mkdir()
        adb.touch()

        with (
            patch.object(runner.shutil, 'which', return_value=sys.executable),
            patch.object(runner.subprocess, 'run', side_effect=simulate_launch),
            patch('builtins.print'),
        ):
            self.assertEqual(runner.main([
                '--device', 'emulator-5554', '--disposable-emulator', '--adb', str(adb),
            ]), 1)

    def test_relative_path_flutter_stays_pinned_when_subprocess_cwd_changes(self):
        caller = Path.cwd()
        project = caller / 'separate repo checkout'
        adb = Path('fake sdk') / 'platform-tools' / ('adb.exe' if os.name == 'nt' else 'adb')
        for launcher_name in ('flutter', 'flutter.bat'):
            with self.subTest(launcher=launcher_name):
                launcher = Path('portable sdk') / 'bin' / launcher_name
                selected = []

                def simulate_launch(command, **kwargs):
                    if command[1] == '-s':
                        return Mock(stdout=self.run_command(command[3:]), stderr='')
                    self.assertEqual(kwargs['cwd'], project)
                    self.assertEqual(command[0], str(caller / launcher))
                    selected.append(command[1])
                    if command[1] == '--no-version-check':
                        return Mock(stdout='{}')
                    self.assertEqual(command[1], 'test')
                    return Mock(returncode=0)

                with (
                    patch.object(runner, 'ROOT', project),
                    patch.object(runner.shutil, 'which', return_value=str(launcher)) as which,
                    patch.object(runner.Path, 'is_file', return_value=True),
                    patch.object(runner.subprocess, 'run', side_effect=simulate_launch),
                    patch('builtins.print'),
                ):
                    self.assertEqual(runner.main([
                        '--device', 'emulator-5554', '--disposable-emulator', '--adb', str(adb),
                    ]), 0)
                which.assert_called_once_with('flutter')
                self.assertEqual(selected, ['--no-version-check', 'test'])

    def test_configured_flutter_sdk_mismatch_blocks_before_tests(self):
        import json
        with TemporaryDirectory() as temp:
            base = Path(temp)
            binary = 'adb.exe' if os.name == 'nt' else 'adb'
            for name in ('checked', 'other'):
                tools = base / name / 'platform-tools'
                tools.mkdir(parents=True)
                (tools / binary).touch()

            def simulate_launch(command, **kwargs):
                if command[1] == '-s':
                    return Mock(stdout=self.run_command(command[3:]), stderr='')
                self.assertEqual(command[1:], ['--no-version-check', 'config', '--machine'])
                return Mock(stdout=json.dumps({'android-sdk': str(base / 'other')}))

            with (
                patch.object(runner.shutil, 'which', return_value=sys.executable),
                patch.object(runner.subprocess, 'run', side_effect=simulate_launch),
                patch('builtins.print') as report,
            ):
                self.assertEqual(runner.main([
                    '--device', 'emulator-5554', '--disposable-emulator',
                    '--adb', str(base / 'checked' / 'platform-tools' / binary),
                ]), 2)
            self.assertIn('different Android SDKs', report.call_args.args[0])

    def test_changed_apk_fails_before_adb(self):
        with TemporaryDirectory() as temp:
            apk = Path(temp) / 'normal.apk'
            apk.write_bytes(b'changed artifact')
            with (
                patch.object(runner.shutil, 'which', return_value=sys.executable) as which,
                patch.object(runner.subprocess, 'run') as shell,
                patch('builtins.print') as report,
            ):
                self.assertEqual(runner.main([
                    '--device', 'emulator-5554', '--disposable-emulator', '--preflight-only',
                    '--apk', str(apk), '--apk-sha256', hashlib.sha256(b'original').hexdigest(),
                ]), 2)
            which.assert_not_called()
            shell.assert_not_called()
            self.assertIn('does not match', report.call_args.args[0])

    def test_incomplete_apk_pin_or_missing_explicit_adb_fails_closed(self):
        for extra in (
            ['--apk-sha256', 'a' * 64],
            ['--apk', 'normal.apk'],
            ['--apk', 'normal.apk', '--apk-sha256', 'not-a-digest'],
            ['--adb', 'unavailable-sdk-adb'],
        ):
            with (
                self.subTest(extra=extra),
                patch.object(runner.shutil, 'which', return_value=sys.executable) as which,
                patch.object(runner.subprocess, 'run') as shell,
                patch('builtins.print'),
            ):
                self.assertEqual(runner.main([
                    '--device', 'emulator-5554', '--disposable-emulator', '--preflight-only',
                    *extra,
                ]), 2)
                which.assert_not_called()
                shell.assert_not_called()

    def test_preflight_only_still_rejects_retained_lifeos_data(self):
        self.responses[('shell', 'pm', 'list', 'packages', '-u', '--user', '0', PACKAGE)] = f'package:{PACKAGE}\n'

        def read_only_adb(command, **kwargs):
            self.assertEqual(command[:3], [sys.executable, '-s', 'emulator-5554'])
            return Mock(stdout=self.run_command(command[3:]), stderr='')

        with (
            patch.object(runner.shutil, 'which', return_value=sys.executable) as which,
            patch.object(runner.subprocess, 'run', side_effect=read_only_adb),
            patch('builtins.print') as print_mock,
        ):
            self.assertEqual(runner.main([
                '--device', 'emulator-5554', '--disposable-emulator', '--preflight-only',
            ]), 2)
        which.assert_called_once_with('adb')
        self.assertIn('retained package data exists', print_mock.call_args.args[0])

    def test_undecodable_adb_output_blocks_before_any_flutter_action(self):
        for preflight_only in (False, True):
            for failure_at in range(1, 7):
                with self.subTest(preflight_only=preflight_only, failure_at=failure_at):
                    observed = []
                    def read_only_adb(command, **kwargs):
                        self.assertEqual(command[:3], [sys.executable, '-s', 'emulator-5554'])
                        observed.append(command[3:])
                        if len(observed) == failure_at:
                            raise UnicodeDecodeError('utf-8', bytes([255]), 0, 1, 'fixture')
                        return Mock(stdout=self.run_command(command[3:]), stderr='')

                    with (
                        patch.object(runner.shutil, 'which', return_value=sys.executable),
                        patch.object(runner.subprocess, 'run', side_effect=read_only_adb),
                        patch('builtins.print') as report,
                    ):
                        args = ['--device', 'emulator-5554', '--disposable-emulator']
                        if preflight_only:
                            args.append('--preflight-only')
                        self.assertEqual(runner.main(args), 2)
                    self.assertEqual(len(observed), failure_at)
                    self.assertIn('ADB preflight output could not be decoded', report.call_args.args[0])
                    self.assertTrue(all('install' not in command for command in observed))
