#!/usr/bin/env python3
"""LOS-P00: local-only Android SDK preflight and non-destructive Flutter creation."""

from __future__ import annotations

import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

PROJECT_NAME = "lifeos"
GENERATED_ROOTS = ("pubspec.yaml", "analysis_options.yaml", ".metadata", "android", "lib", "test")
REQUIRED_ROOTS = ("pubspec.yaml", "android", "lib")
ORG_PATTERN = re.compile(r"[a-z][a-z0-9]*(?:\.[a-z][a-z0-9]*)+")


class BootstrapError(RuntimeError):
    pass


def exists(path: Path) -> bool:
    return path.exists() or path.is_symlink()


def sdk_directory() -> Path | None:
    configured = [os.environ.get("ANDROID_HOME"), os.environ.get("ANDROID_SDK_ROOT")]
    defaults = [Path.home() / "Android" / "Sdk", Path.home() / "Library" / "Android" / "sdk"]
    if os.environ.get("LOCALAPPDATA"):
        defaults.append(Path(os.environ["LOCALAPPDATA"]) / "Android" / "Sdk")
    for candidate in [Path(p) for p in configured if p] + defaults:
        if candidate.is_dir():
            return candidate
    return None


def inventory() -> tuple[dict[str, str], list[str]]:
    found = {}
    missing = []
    for tool in ("flutter", "dart"):
        location = shutil.which(tool)
        if location:
            found[tool] = location
        else:
            missing.append(tool)
    # Gradle uses a compiler, not just a Java runtime. Respect JAVA_HOME and
    # require java/javac from the same bin directory to avoid a JRE-only host.
    exe = ".exe" if os.name == "nt" else ""
    java_home = os.environ.get("JAVA_HOME")
    if java_home:
        java_bin = Path(java_home) / "bin"
    else:
        java = shutil.which("java")
        java_bin = Path(java).resolve().parent if java else None
    for tool in ("java", "javac"):
        candidate = java_bin / (tool + exe) if java_bin else None
        if candidate is not None and candidate.is_file() and os.access(candidate, os.X_OK):
            found[tool] = str(candidate)
        else:
            missing.append(tool + " (full JDK required, set JAVA_HOME)")
    sdk = sdk_directory()
    if sdk is None:
        missing.append("Android SDK (ANDROID_HOME / ANDROID_SDK_ROOT)")
    else:
        found["Android SDK"] = str(sdk)
        adb = sdk / "platform-tools" / ("adb.exe" if os.name == "nt" else "adb")
        if adb.is_file():
            found["adb"] = str(adb)
        else:
            missing.append("Android SDK platform-tools/adb")
        for directory in ("platforms", "build-tools"):
            folder = sdk / directory
            if not folder.is_dir() or not any(p.is_dir() for p in folder.iterdir()):
                missing.append(f"Android SDK {directory}")
    return found, missing


def generate(root: Path, org: str, flutter: str) -> None:
    if not ORG_PATTERN.fullmatch(org):
        raise BootstrapError("Use a lowercase reverse-domain organization, e.g. com.example.")
    if not (root / "LifeOS_PRD.md").is_file() or not (root / "DEVELOPMENT_TRACKER.md").is_file():
        raise BootstrapError("Run from the LifeOS repository containing both specifications.")
    conflicts = [name for name in GENERATED_ROOTS if exists(root / name)]
    if conflicts:
        raise BootstrapError("Existing project paths will not be overwritten: " + ", ".join(conflicts))
    created: list[Path] = []
    with tempfile.TemporaryDirectory(prefix="lifeos-flutter-") as temp:
        staged = Path(temp) / PROJECT_NAME
        subprocess.run(
            [
                flutter, "create", "--empty", "--no-pub", "--platforms=android",
                "--project-name", PROJECT_NAME, "--org", org, str(staged),
            ],
            check=True,
        )
        if not all(exists(staged / name) for name in REQUIRED_ROOTS):
            raise BootstrapError("Flutter did not generate the expected project; repository unchanged.")
        if not (staged / "lib" / "main.dart").is_file():
            raise BootstrapError("Flutter did not generate lib/main.dart; repository unchanged.")
        # Never copy an SDK path, build output, generated credentials, or IDE metadata.
        ignore = shutil.ignore_patterns("local.properties", "key.properties", ".gradle", "build", "*.jks", "*.keystore")
        try:
            for name in GENERATED_ROOTS:
                source, target = staged / name, root / name
                if not exists(source):
                    continue
                if exists(target):
                    raise BootstrapError(f"Project path appeared during setup: {name}")
                if source.is_symlink():
                    raise BootstrapError(f"Unexpected generated symlink: {name}")
                if source.is_dir():
                    # Create first so rollback never deletes a pre-existing directory.
                    target.mkdir()
                    created.append(target)
                    shutil.copytree(source, target, dirs_exist_ok=True, ignore=ignore)
                else:
                    with target.open("xb") as output:
                        created.append(target)
                        with source.open("rb") as input_file:
                            shutil.copyfileobj(input_file, output)
                    shutil.copymode(source, target)
        except BaseException:
            for target in reversed(created):
                if target.is_dir():
                    shutil.rmtree(target)
                else:
                    target.unlink(missing_ok=True)
            raise


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=("check", "init"))
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--org", help="Owner-selected organization for the Android package ID.")
    args = parser.parse_args(argv)
    found, missing = inventory()
    for tool, location in found.items():
        print(f"FOUND {tool}: {location}")
    for name in missing:
        print(f"MISSING {name}", file=sys.stderr)
    if missing:
        print("BLOCKED: install the missing Android/Flutter prerequisites before initialization.", file=sys.stderr)
        return 2
    if args.command == "check":
        print("Prerequisites found. Running Flutter toolchain diagnostics.")
        try:
            subprocess.run([found["flutter"], "--version"], check=True)
            subprocess.run([found["dart"], "--version"], check=True)
            subprocess.run([found["java"], "-version"], check=True)
            subprocess.run([found["javac"], "-version"], check=True)
            subprocess.run([found["adb"], "version"], check=True)
            subprocess.run([found["flutter"], "doctor", "-v"], check=True)
        except (OSError, subprocess.CalledProcessError) as error:
            print(f"Diagnostic failed: {error}", file=sys.stderr)
            return 1
        print("Diagnostics completed. Review Flutter doctor Android findings before marking P00-11 verified.")
        return 0
    if not args.org:
        parser.error("init requires --org; review the Android package ID before use")
    try:
        generate(args.root.resolve(), args.org, found["flutter"])
    except (BootstrapError, OSError, subprocess.CalledProcessError) as error:
        print(f"Initialization failed: {error}", file=sys.stderr)
        return 1
    print(f"Generated Android Flutter shell ({args.org}.{PROJECT_NAME}). No features verified.")
    print("Run flutter pub get, flutter analyze, flutter test and flutter build apk --debug after creating the baseline tests.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
