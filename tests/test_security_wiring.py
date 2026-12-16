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
