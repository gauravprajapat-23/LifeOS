import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
import xml.etree.ElementTree as ET

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from prepare_android import ANDROID_NS, BootstrapError, materialize, configure_manifest


class PrepareAndroidTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        (self.root / "pubspec.yaml").write_text("name: lifeos")
        (self.root / "lib").mkdir()
        (self.root / "lib/main.dart").write_text("original")
        self.activity = Path("app/src/main/kotlin/com/gauravprajapat/lifeos/MainActivity.kt")
        (self.root / "android_seed" / self.activity).parent.mkdir(parents=True)
        (self.root / "android_seed" / self.activity).write_text("security overlay")

    def fake_flutter(self, args, check):
        android = Path(args[-1]) / "android"
        (android / "app/src/main").mkdir(parents=True)
        (android / "gradle/wrapper").mkdir(parents=True)
        (android / "gradle/wrapper/gradle-wrapper.jar").write_bytes(b"synthetic")
        (android / "gradlew").write_text("synthetic")
        (android / "local.properties").write_text("developer-local path")
        (android / "app/build.gradle.kts").write_text(
            'namespace = "com.gauravprajapat.lifeos"\n'
            'applicationId = "com.gauravprajapat.lifeos"\n'
            'minSdk = flutter.minSdkVersion\n'
        )
        (android / "app/src/main/AndroidManifest.xml").write_text(
            f'<manifest xmlns:android="{ANDROID_NS}"><application/></manifest>'
        )

    @patch("prepare_android.subprocess.run")
    def test_materialization_preserves_dart_and_installs_native_overlay(self, run):
        run.side_effect = self.fake_flutter
        materialize(self.root, "flutter")
        self.assertEqual((self.root / "lib/main.dart").read_text(), "original")
        self.assertEqual((self.root / "android" / self.activity).read_text(), "security overlay")
        self.assertFalse((self.root / "android/local.properties").exists())
        self.assertIn("maxOf(flutter.minSdkVersion, 23)", (self.root / "android/app/build.gradle.kts").read_text())
        app = ET.parse(self.root / "android/app/src/main/AndroidManifest.xml").getroot().find("application")
        self.assertEqual(app.get(f"{{{ANDROID_NS}}}allowBackup"), "false")

    @patch("prepare_android.subprocess.run")
    def test_existing_android_never_overwritten(self, run):
        (self.root / "android").mkdir()
        with self.assertRaises(BootstrapError):
            materialize(self.root, "flutter")
        run.assert_not_called()

    @patch("prepare_android.subprocess.run")
    def test_flutter_error_leaves_no_android_directory(self, run):
        run.side_effect = subprocess.CalledProcessError(1, ["flutter"])
        with self.assertRaises(subprocess.CalledProcessError):
            materialize(self.root, "flutter")
        self.assertFalse((self.root / "android").exists())

    def test_release_manifest_with_permission_rejected(self):
        manifest = self.root / "manifest.xml"
        manifest.write_text(f'<manifest xmlns:android="{ANDROID_NS}"><uses-permission android:name="android.permission.INTERNET"/><application/></manifest>')
        with self.assertRaises(BootstrapError):
            configure_manifest(manifest)


if __name__ == "__main__":
    unittest.main()
