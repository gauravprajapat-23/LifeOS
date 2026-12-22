#!/usr/bin/env python3
"""Inspect a real APK with the Android SDK's apkanalyzer; fail closed on drift."""
from __future__ import annotations

import argparse
import hashlib
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import sys
import xml.etree.ElementTree as ET

PACKAGE = 'com.gauravprajapat.lifeos'
NS = '{http://schemas.android.com/apk/res/android}'
DOMAINS = {'root', 'file', 'database', 'sharedpref', 'external',
           'device_root', 'device_file', 'device_database', 'device_sharedpref'}


class ManifestFailure(Exception):
    pass


def require(condition: bool, message: str) -> None:
    if not condition:
        raise ManifestFailure(message)


def backup_resource_refs(resource_dump: str) -> dict[str, str]:
    """Resolve binary XML resource IDs to the actual, single default XML files."""
    names = {'xml/lifeos_backup_rules', 'xml/lifeos_data_extraction_rules'}
    entries: dict[str, tuple[str, list[str]]] = {}
    package = None
    active = None
    for line in resource_dump.splitlines():
        pkg = re.match(r"^Package name=(\S+) id=", line)
        if pkg:
            package = pkg.group(1)
            active = None
        resource = re.match(r"^\s+resource (0x[0-9a-fA-F]+) (\S+)", line)
        if resource:
            active = resource.group(2) if package == PACKAGE and resource.group(2) in names else None
            if active:
                require(active not in entries, 'Duplicate backup resource ID.')
                entries[active] = (resource.group(1).lower(), [])
            continue
        if active and line.lstrip().startswith('type '):
            active = None
        elif active and line.strip():
            entries[active][1].append(line.strip())
    require(set(entries) == names, 'APK resource table lacks expected backup resources.')
    for name, (_, configurations) in entries.items():
        require(configurations == [f'() (file) res/{name}.xml type=XML'],
                'Backup resource must have only the expected default XML configuration.')
    return {name: '@ref/' + resource_id for name, (resource_id, _) in entries.items()}


def check_manifest(source: str, variant: str, refs: dict[str, str] | None = None) -> set[str]:
    require(variant in {'debug', 'profile', 'release'}, 'Unknown APK variant.')
    root = ET.fromstring(source)
    require(root.tag == 'manifest' and root.get('package') == PACKAGE, 'Unexpected application ID.')
    sdk = root.find('uses-sdk')
    require(sdk is not None and sdk.get(NS + 'minSdkVersion') == '24' and
            sdk.get(NS + 'targetSdkVersion') == '36', 'Unexpected Android min/target SDK.')
    app = root.find('application')
    require(app is not None, 'Application manifest is missing.')
    require(app.get(NS + 'allowBackup') == 'false', 'OS backup must be disabled.')
    for attribute, resource in (('fullBackupContent', 'xml/lifeos_backup_rules'),
                                ('dataExtractionRules', 'xml/lifeos_data_extraction_rules')):
        expected = {'@' + resource}
        if refs is not None:
            expected.add(refs[resource])
        require(app.get(NS + attribute) in expected, 'Expected backup exclusion resource is not linked.')
    require(app.get(NS + 'usesCleartextTraffic') != 'true', 'Cleartext traffic must not be explicitly enabled.')
    debuggable = app.get(NS + 'debuggable', 'false')
    require(debuggable == ('true' if variant in {'debug', 'profile'} else 'false'), 'Unexpected debuggable setting.')

    permissions = {node.get(NS + 'name') for node in root if node.tag.startswith('uses-permission')}
    expected = {'android.permission.INTERNET'} if variant in {'debug', 'profile'} else set()
    # AndroidX may add an app-private signature permission for dynamically
    # registered receivers; it is not a broad platform/runtime permission.
    private_permission = PACKAGE + '.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION'
    if private_permission in permissions:
        declarations = [node for node in root.findall('permission') if node.get(NS + 'name') == private_permission]
        require(len(declarations) == 1 and declarations[0].get(NS + 'protectionLevel') in {'signature', '0x2', '0x00000002'},
                'Dynamic receiver permission is not app-private signature protected.')
        expected.add(private_permission)
    require(permissions == expected, 'Unexpected APK permission declaration or missing development INTERNET permission.')

    launcher = []
    for component in app:
        if component.tag not in {'activity', 'activity-alias', 'service', 'receiver', 'provider'}:
            continue
        name = component.get(NS + 'name', '')
        is_main = component.tag == 'activity' and name in {'.MainActivity', PACKAGE + '.MainActivity'}
        exported = component.get(NS + 'exported')
        if is_main:
            require(exported == 'true', 'Launcher activity is not exported.')
            filters = component.findall('intent-filter')
            require(len(filters) == 1, 'Launcher has unexpected external intent filters.')
            require({node.get(NS + 'name') for node in filters[0].findall('action')} == {'android.intent.action.MAIN'},
                    'Launcher action is unexpected.')
            require({node.get(NS + 'name') for node in filters[0].findall('category')} == {'android.intent.category.LAUNCHER'},
                    'Launcher category is unexpected.')
            require(not filters[0].findall('data'), 'Launcher contains unexpected external data route.')
            launcher.append(name)
        else:
            require(exported == 'false' or (exported is None and not component.findall('intent-filter')),
                    'Unexpected exported component.')
    require(len(launcher) == 1, 'Expected exactly one launcher activity.')
    return permissions


def check_backup_rules(legacy: str, modern: str) -> None:
    old = ET.fromstring(legacy)
    new = ET.fromstring(modern)
    require(old.tag == 'full-backup-content' and new.tag == 'data-extraction-rules', 'Unexpected backup XML structure.')
    require([child.tag for child in new] == ['cloud-backup', 'device-transfer'], 'Missing or unexpected backup sections.')
    for section in (old, new.find('cloud-backup'), new.find('device-transfer')):
        require(section is not None and all(node.tag == 'exclude' for node in section), 'Backup rules contain unexpected includes.')
        require(len(section) == len(DOMAINS) and {node.get('domain') for node in section} == DOMAINS,
                'Backup exclusions do not cover all required storage domains.')
        require(all(node.get('path') == '.' for node in section), 'Backup path exclusion is incomplete.')


def _apk_digest(path: Path) -> str:
    sha256 = hashlib.sha256()
    with path.open('rb') as file:
        for chunk in iter(lambda: file.read(1024 * 1024), b''):
            sha256.update(chunk)
    return sha256.hexdigest()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--apk', required=True, type=Path)
    parser.add_argument('--apkanalyzer', required=True, type=Path, help='Android SDK apkanalyzer executable')
    parser.add_argument('--aapt2', required=True, type=Path, help='Android SDK build-tools aapt2 executable')
    parser.add_argument('--variant', choices=('debug', 'profile', 'release'), default='debug')
    args = parser.parse_args()
    if not args.apk.is_file() or not args.apkanalyzer.is_file() or not args.aapt2.is_file():
        print('BLOCKED: actual APK, apkanalyzer and aapt2 executables are required.', file=sys.stderr)
        return 2

    apk = args.apk.resolve()
    analyzer = args.apkanalyzer.resolve()
    aapt = args.aapt2.resolve()
    try:
        with tempfile.TemporaryDirectory(prefix='lifeos-manifest-') as directory:
            # All readers must inspect the same bytes, even if a build replaces
            # the original path while the SDK tools are running.
            snapshot = Path(directory) / 'inspection.apk'
            shutil.copyfile(apk, snapshot)

            def read(*command: str) -> str:
                result = subprocess.run([str(analyzer), *command, str(snapshot)],
                                        capture_output=True, text=True, timeout=60, check=True)
                return result.stdout

            dump = subprocess.run([str(aapt), 'dump', 'resources', str(snapshot)],
                                  capture_output=True, text=True, timeout=60, check=True).stdout
            permissions = check_manifest(read('manifest', 'print'), args.variant, backup_resource_refs(dump))
            check_backup_rules(read('resources', 'xml', '--file', '/res/xml/lifeos_backup_rules.xml'),
                               read('resources', 'xml', '--file', '/res/xml/lifeos_data_extraction_rules.xml'))
            digest = _apk_digest(snapshot)
            if _apk_digest(apk) != digest:
                raise ManifestFailure('APK changed during inspection. Retry with the finished build.')
    except (ManifestFailure, ET.ParseError, OSError, subprocess.SubprocessError, UnicodeError) as exc:
        print(f'FAILED: APK manifest/backup policy not verified ({type(exc).__name__}).', file=sys.stderr)
        if isinstance(exc, ManifestFailure):
            print(str(exc), file=sys.stderr)
        return 1
    print(f'PASS: {args.variant} APK manifest and both packaged backup rules verified.')
    print('Permissions: ' + (', '.join(sorted(permissions)) or 'none'))
    print(f'APK SHA-256: {digest}')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
