#!/usr/bin/env python3
"""Materialize the SDK-generated Android shell without replacing LifeOS source."""
from __future__ import annotations

from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET

from bootstrap import inventory, BootstrapError

ORG = "com.gauravprajapat"
PACKAGE = f"{ORG}.lifeos"
ANDROID_NS = "http://schemas.android.com/apk/res/android"
ET.register_namespace("android", ANDROID_NS)


def configure_manifest(manifest: Path) -> None:
    tree = ET.parse(manifest)
    root = tree.getroot()
    if root.tag != "manifest":
        raise BootstrapError("Unexpected Flutter manifest template")
    if root.findall("uses-permission") or root.findall("uses-permission-sdk-23"):
        raise BootstrapError("Unexpected release permissions; review template before continuing.")
    app = root.find("application")
    if app is None:
        raise BootstrapError("Missing generated Android application")
    app.set(f"{{{ANDROID_NS}}}label", "LifeOS")
    app.set(f"{{{ANDROID_NS}}}allowBackup", "false")
    app.set(f"{{{ANDROID_NS}}}fullBackupContent", "@xml/lifeos_backup_rules")
    app.set(f"{{{ANDROID_NS}}}dataExtractionRules", "@xml/lifeos_data_extraction_rules")
    tree.write(manifest, encoding="utf-8", xml_declaration=True)


def materialize(root: Path, flutter: str) -> None:
    if not (root / "pubspec.yaml").is_file() or not (root / "lib/main.dart").is_file():
        raise BootstrapError("LifeOS source is missing")
    if (root / "android").exists() or (root / "android").is_symlink():
        raise BootstrapError("Android project already exists; never overwrite it.")
    overlay = root / "android_seed"
    entrypoint = overlay / "app/src/main/kotlin/com/gauravprajapat/lifeos/MainActivity.kt"
    if not entrypoint.is_file():
        raise BootstrapError("Android security adapter missing; no project generated.")
    with tempfile.TemporaryDirectory(prefix="lifeos-android-") as temp:
        project = Path(temp) / "lifeos"
        subprocess.run(
            [flutter, "create", "--empty", "--no-pub", "--platforms=android",
             "--org", ORG, "--project-name", "lifeos", str(project)],
            check=True,
        )
        android = project / "android"
        if not android.is_dir() or not (android / "gradlew").is_file():
            raise BootstrapError("Incomplete generated Android shell")
        if not (android / "gradle/wrapper/gradle-wrapper.jar").is_file():
            raise BootstrapError("Generated Gradle wrapper JAR missing")
        build = android / "app/build.gradle.kts"
        if not build.is_file():
            raise BootstrapError("Expected Flutter Kotlin Gradle template; manual review needed")
        config = build.read_text(encoding="utf-8")
        if f'namespace = "{PACKAGE}"' not in config or f'applicationId = "{PACKAGE}"' not in config:
            raise BootstrapError("Unexpected Android package ID")
        if config.count("minSdk = flutter.minSdkVersion") != 1:
            raise BootstrapError("Review generated minSdk before applying API 23 requirement")
        build.write_text(
            config.replace("minSdk = flutter.minSdkVersion", "minSdk = maxOf(flutter.minSdkVersion, 23)"),
            encoding="utf-8",
        )
        configure_manifest(android / "app/src/main/AndroidManifest.xml")
        # Overlay only authored Android source/resources. Never copy local build
        # configuration or signing material from the temporary Flutter project.
        for source in overlay.rglob("*"):
            if source.is_symlink():
                raise BootstrapError("Unexpected source symlink in Android overlay")
            if source.is_file():
                target = android / source.relative_to(overlay)
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(source, target)
        for name in ("local.properties", "key.properties"):
            (android / name).unlink(missing_ok=True)
            (android / "app" / name).unlink(missing_ok=True)
        # mkdir first: on conflict, do not delete somebody else's Android dir.
        dest = root / "android"
        dest.mkdir()
        try:
            shutil.copytree(android, dest, dirs_exist_ok=True)
        except BaseException:
            shutil.rmtree(dest)
            raise


def main() -> int:
    root = Path(__file__).resolve().parents[1]
    found, missing = inventory()
    if missing:
        print("BLOCKED: " + ", ".join(missing), file=sys.stderr)
        return 2
    try:
        materialize(root, found["flutter"])
    except (BootstrapError, OSError, subprocess.CalledProcessError, ET.ParseError) as exc:
        print(f"Android preparation failed: {exc}", file=sys.stderr)
        return 1
    print("Android shell generated. Run dependency resolution, generation, analysis and build.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
