"""Static source contract checks, not Android Keystore or encryption tests."""
import unittest
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "android_seed/app/src/main"
NATIVE = SOURCE / "kotlin/com/gauravprajapat/lifeos"
DART = ROOT / "lib/core/security"


class SecurityWiringTests(unittest.TestCase):
    def test_bootstrap_never_initializes_or_resets_keys(self):
        source = "\n".join(p.read_text() for p in (ROOT / "lib/app").rglob("*.dart"))
        self.assertIn("crypto.inspectState()", source)
        self.assertNotIn("initializeFreshStore(", source)

    def test_channel_methods_match_android_adapter(self):
        entry = (NATIVE / "MainActivity.kt").read_text()
        dart = (DART / "life_os_crypto_channel.dart").read_text()
        channel = "lifeos.security/records.v1"
        self.assertIn(channel, entry)
        self.assertIn(channel, dart)
        for method in ("state", "initializeFreshStore", "seal", "open"):
            self.assertIn(f'"{method}"', entry)
            self.assertIn(f"'{method}'", dart)

    def test_materialized_android_security_overlay_matches_seed(self):
        android = ROOT / "android/app/src/main"
        if not android.is_dir():
            self.skipTest("Android shell not generated")
        for seed in SOURCE.rglob("*"):
            if seed.is_file():
                target = android / seed.relative_to(SOURCE)
                self.assertEqual(seed.read_bytes(), target.read_bytes(), str(target))
        manifest = ET.parse(android / "AndroidManifest.xml").getroot()
        ns = "{http://schemas.android.com/apk/res/android}"
        app = manifest.find("application")
        self.assertEqual(app.get(ns + "allowBackup"), "false")
        self.assertEqual(app.get(ns + "fullBackupContent"), "@xml/lifeos_backup_rules")
        self.assertEqual(app.get(ns + "dataExtractionRules"), "@xml/lifeos_data_extraction_rules")
        self.assertEqual(manifest.findall("uses-permission"), [])
        self.assertEqual(manifest.findall("uses-permission-sdk-23"), [])

    def test_backup_exclusions_cover_all_storage_domains(self):
        expected = {
            "root", "file", "database", "sharedpref", "external",
            "device_root", "device_file", "device_database", "device_sharedpref",
        }
        old = ET.parse(SOURCE / "res/xml/lifeos_backup_rules.xml").getroot()
        new = ET.parse(SOURCE / "res/xml/lifeos_data_extraction_rules.xml").getroot()
        for section in (old, new.find("cloud-backup"), new.find("device-transfer")):
            self.assertIsNotNone(section)
            self.assertEqual({node.get("domain") for node in section.findall("exclude")}, expected)
            self.assertTrue(all(node.get("path") == "." for node in section.findall("exclude")))


if __name__ == "__main__":
    unittest.main()
