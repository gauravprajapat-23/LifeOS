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
        self.crypto = self.activity.with_name("AndroidRecordCrypto.kt")
        (self.root / "android_seed" / self.crypto).write_text("crypto fixture")
        self.auth = self.activity.with_name("AndroidPrivateAuthenticator.kt")
        (self.root / "android_seed" / self.auth).write_text("auth fixture")
        self.backup = Path("app/src/main/res/xml/lifeos_backup_rules.xml")
        self.extraction = Path("app/src/main/res/xml/lifeos_data_extraction_rules.xml")
        (self.root / "android_seed" / self.backup).parent.mkdir(parents=True)
        for resource in (self.backup, self.extraction):
            (self.root / "android_seed" / resource).write_text("<fixture/>")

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
            'buildTypes {\n'
            '    release {\n'
            '        // Signing with the debug keys for now, so `flutter run --release` works.\n'
            '        signingConfig = signingConfigs.getByName("debug")\n'
            '    }\n'
            '}\n'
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
        gradle = (self.root / "android/app/build.gradle.kts").read_text()
        self.assertIn("signingConfig = null", gradle)
        self.assertNotIn('signingConfigs.getByName("debug")', gradle)
        for source in (self.crypto, self.auth, self.backup, self.extraction):
            self.assertEqual(
                (self.root / "android" / source).read_bytes(),
                (self.root / "android_seed" / source).read_bytes(),
            )
        self.assertIn("maxOf(flutter.minSdkVersion, 23)", (self.root / "android/app/build.gradle.kts").read_text())
        app = ET.parse(self.root / "android/app/src/main/AndroidManifest.xml").getroot().find("application")
        self.assertEqual(app.get(f"{{{ANDROID_NS}}}allowBackup"), "false")

    @patch("prepare_android.subprocess.run")
    def test_incomplete_overlay_refuses_before_invoking_flutter(self, run):
        for source in (self.crypto, self.auth, self.backup, self.extraction):
            target = self.root / "android_seed" / source
            contents = target.read_bytes()
            try:
                with self.subTest(source=source):
                    target.unlink()
                    with self.assertRaises(BootstrapError):
                        materialize(self.root, "flutter")
                    run.assert_not_called()
                    self.assertFalse((self.root / "android").exists())
            finally:
                target.write_bytes(contents)

    @patch("prepare_android.subprocess.run")
    def test_unrecognized_release_template_refuses_materialization(self, run):
        def altered_template(args, check):
            self.fake_flutter(args, check)
            build = Path(args[-1]) / "android/app/build.gradle.kts"
            build.write_text(build.read_text().replace(
                'signingConfig = signingConfigs.getByName("debug")',
                'signingConfig = signingConfigs.getByName("release")',
            ))
        run.side_effect = altered_template
        with self.assertRaises(BootstrapError):
            materialize(self.root, "flutter")
        self.assertFalse((self.root / "android").exists())

    @patch("prepare_android.subprocess.run")
    def test_overlay_cannot_replace_reviewed_gradle_signing_policy(self, run):
        (self.root / "android_seed/app/build.gradle.kts").write_text(
            'signingConfig = signingConfigs.getByName("debug")'
        )
        run.side_effect = self.fake_flutter
        with self.assertRaises(BootstrapError):
            materialize(self.root, "flutter")
        run.assert_not_called()
        self.assertFalse((self.root / "android").exists())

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



class ManifestPreparationValidationTests(unittest.TestCase):
    def test_all_permission_tag_variants_are_rejected_before_writing(self):
        for tag in ('uses-permission', 'uses-permission-sdk-23', 'uses-permission-sdk-m'):
            with self.subTest(tag=tag):
                root = ET.fromstring(
                    f'<manifest xmlns:android="{ANDROID_NS}"><{tag} '
                    'android:name="android.permission.INTERNET"/><application/></manifest>'
                )
                tree = ET.ElementTree(root)
                with patch("prepare_android.ET.parse", return_value=tree), patch.object(tree, "write") as write:
                    with self.assertRaises(BootstrapError):
                        configure_manifest(Path("synthetic-manifest.xml"))
                    write.assert_not_called()

if __name__ == "__main__":
    unittest.main()
