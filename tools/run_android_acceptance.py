#!/usr/bin/env python3
"""Run real integration tests only on a verified, disposable Android emulator.

Never clears data or resets keys directly, and never selects a device implicitly.
Flutter may uninstall the test installation as part of integration cleanup.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
from typing import Callable

PACKAGE = 'com.gauravprajapat.lifeos'
ROOT = Path(__file__).resolve().parents[1]


class AcceptanceBlocked(Exception):
    pass


def preflight(serial: str, run: Callable[[list[str]], str]) -> None:
    if not re.fullmatch(r'emulator-[0-9]+', serial):
        raise AcceptanceBlocked('Only an explicitly selected emulator is supported.')
    if run(['get-state']).strip() != 'device':
        raise AcceptanceBlocked('Emulator is not connected and ready.')
    if (run(['shell', 'getprop', 'ro.kernel.qemu']).strip() != '1'
            and run(['shell', 'getprop', 'ro.boot.qemu']).strip() != '1'):
        raise AcceptanceBlocked('Android did not identify itself as an emulator.')
    if run(['shell', 'getprop', 'sys.boot_completed']).strip() != '1':
        raise AcceptanceBlocked('Emulator boot has not completed.')
    users = re.findall(r'UserInfo\{(\d+):', run(['shell', 'pm', 'list', 'users']))
    if users != ['0']:
        raise AcceptanceBlocked('Require a single-user disposable emulator (user 0).')
    current = run(['shell', 'am', 'get-current-user']).strip()
    if current != '0':
        raise AcceptanceBlocked('Emulator is not running its primary user.')
    # -u includes uninstalled packages that retained their data. Refuse even
    # if installed state is false; never replace or clear a prior generation.
    packages = run(['shell', 'pm', 'list', 'packages', '-u', '--user', '0', PACKAGE])
    if packages.strip():
        raise AcceptanceBlocked('Package or retained package data exists; select a new emulator.')


def flutter_android_environment(flutter: str, adb: str) -> dict[str, str]:
    """Keep Flutter on the preflight SDK, without altering global configuration."""
    try:
        result = subprocess.run(
            [flutter, '--no-version-check', 'config', '--machine'],
            cwd=ROOT, check=True, capture_output=True, text=True, timeout=60,
        )
        config = json.loads(result.stdout)
        if not isinstance(config, dict):
            raise ValueError('Unexpected Flutter config')
        adb_name = 'adb.exe' if os.name == 'nt' else 'adb'
        if 'android-sdk' in config:
            value = config['android-sdk']
            if not isinstance(value, str) or not value.strip():
                raise ValueError('Invalid Android SDK')
            sdk = ROOT / value
            if not ((sdk / 'platform-tools').is_dir() or (sdk / 'licenses').is_dir()):
                sdk /= 'sdk'
            if not (sdk / 'platform-tools' / adb_name).samefile(adb):
                raise AcceptanceBlocked('Flutter and preflight use different Android SDKs. '
                                        'Use --adb from the configured Flutter SDK.')
        else:
            checked = Path(adb).resolve()
            if checked.parent.name != 'platform-tools' or checked.name.lower() != adb_name:
                raise ValueError('Use the platform-tools ADB')
            sdk = checked.parent.parent
    except (OSError, subprocess.SubprocessError, ValueError):
        raise AcceptanceBlocked("Could not verify Flutter's Android SDK ADB. "
                                'Use --adb with the SDK platform-tools executable.') from None
    return {**os.environ, 'ANDROID_HOME': str(sdk), 'ANDROID_SDK_ROOT': str(sdk)}


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--device', required=True, help='Explicit disposable emulator serial')
    parser.add_argument('--disposable-emulator', action='store_true', required=True,
                        help='Confirm this emulator contains no user data and may receive synthetic test records')
    parser.add_argument('--preflight-only', action='store_true',
                        help='Check the selected emulator without invoking Flutter or installing anything')
    parser.add_argument('--adb', type=Path, help='Explicit SDK platform-tools executable (no PATH fallback)')
    parser.add_argument('--apk', type=Path, help='Normal APK to check in preflight-only mode')
    parser.add_argument('--apk-sha256', help='SHA-256 from manifest verification of that normal APK')
    args = parser.parse_args(argv)
    if args.apk is not None or args.apk_sha256 is not None:
        if not args.preflight_only or args.apk is None or not re.fullmatch(r'[A-Fa-f0-9]{64}', args.apk_sha256 or ''):
            print('BLOCKED: Specify --apk and the verified --apk-sha256 together with --preflight-only.', file=sys.stderr)
            return 2
        digest = hashlib.sha256()
        try:
            with args.apk.open('rb') as artifact:
                for chunk in iter(lambda: artifact.read(1024 * 1024), b''):
                    digest.update(chunk)
        except OSError:
            print('BLOCKED: Cannot read the verified normal APK.', file=sys.stderr)
            return 2
        if digest.hexdigest() != args.apk_sha256.lower():
            print('BLOCKED: Normal APK does not match the manifest-verifier SHA-256.', file=sys.stderr)
            return 2

    sdk = os.environ.get('ANDROID_HOME') or os.environ.get('ANDROID_SDK_ROOT')
    if args.adb is not None:
        # A basename passed to subprocess can otherwise search PATH again.
        adb = str(args.adb.absolute())
    else:
        adb = shutil.which('adb') or (str(Path(sdk) / 'platform-tools' / ('adb.exe' if os.name == 'nt' else 'adb')) if sdk else None)
    if not adb or not Path(adb).is_file():
        print('BLOCKED: Android platform tools missing.', file=sys.stderr)
        return 2
    flutter = None if args.preflight_only else shutil.which('flutter')
    if flutter is not None:
        # Both Flutter subprocesses run from ROOT, not the caller's directory.
        flutter = str(Path(flutter).absolute())
    if not args.preflight_only and not flutter:
        print('BLOCKED: Flutter missing.', file=sys.stderr)
        return 2

    def run(command: list[str]) -> str:
        try:
            result = subprocess.run([adb, '-s', args.device, *command],
                                    check=True, capture_output=True, text=True, timeout=15)
        except UnicodeError:
            raise AcceptanceBlocked('ADB preflight output could not be decoded.') from None
        except (OSError, subprocess.SubprocessError):
            raise AcceptanceBlocked('ADB preflight command failed.') from None
        if result.stderr.strip():
            raise AcceptanceBlocked('ADB reported an unexpected diagnostic.')
        return result.stdout

    try:
        preflight(args.device, run)
        flutter_env = flutter_android_environment(flutter, adb) if flutter is not None else None
    except AcceptanceBlocked as exc:
        print(f'BLOCKED: {exc}', file=sys.stderr)
        return 2
    print('Disposable emulator preflight passed; no existing LifeOS package found.', flush=True)
    if args.preflight_only:
        return 0
    try:
        return subprocess.run(
            [flutter, 'test', '--no-pub', '--reporter', 'expanded',
             '--dart-define=LIFEOS_DISPOSABLE_TEST_DEVICE=true',
             '-d', args.device, 'integration_test/foundation_android_test.dart'],
            cwd=ROOT, env=flutter_env,
        ).returncode
    except OSError:
        print('BLOCKED: Could not start Flutter integration tests. Check the Flutter launcher.',
              file=sys.stderr)
        return 2


if __name__ == '__main__':
    raise SystemExit(main())
