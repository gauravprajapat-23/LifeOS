import sys
from pathlib import Path
import unittest
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
from verify_android_manifest import check_manifest, check_backup_rules, backup_resource_refs, ManifestFailure, NS, PACKAGE


class ManifestPolicyTest(unittest.TestCase):
    def fixture(self, variant='debug'):
        # Synthetic merged XML, never recorded as an actual APK inspection.
        root = ET.parse(ROOT / 'android/app/src/main/AndroidManifest.xml').getroot()
        root.set('package', PACKAGE)
        sdk = ET.SubElement(root, 'uses-sdk')
        sdk.set(NS + 'minSdkVersion', '24')
        sdk.set(NS + 'targetSdkVersion', '36')
        root.find('application').set(NS + 'debuggable', 'true' if variant in ('debug', 'profile') else 'false')
        if variant in ('debug', 'profile'):
            ET.SubElement(root, 'uses-permission', {NS + 'name': 'android.permission.INTERNET'})
        return root

    def verify(self, root, variant='debug'):
        return check_manifest(ET.tostring(root, encoding='unicode'), variant)

    def test_debug_and_release_expected_permissions(self):
        self.assertEqual(self.verify(self.fixture()), {'android.permission.INTERNET'})
        self.assertEqual(self.verify(self.fixture('release'), 'release'), set())
        self.assertEqual(self.verify(self.fixture('profile'), 'profile'), {'android.permission.INTERNET'})

    def test_sensitive_permission_rejected(self):
        root = self.fixture()
        ET.SubElement(root, 'uses-permission-sdk-23', {NS + 'name': 'android.permission.READ_CONTACTS'})
        with self.assertRaises(ManifestFailure):
            self.verify(root)

    def test_unprotected_receiver_permission_rejected(self):
        root = self.fixture()
        name = PACKAGE + '.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION'
        ET.SubElement(root, 'uses-permission', {NS + 'name': name})
        with self.assertRaises(ManifestFailure):
            self.verify(root)
        ET.SubElement(root, 'permission', {NS + 'name': name, NS + 'protectionLevel': 'signature'})
        self.assertIn(name, self.verify(root))
        root.find('permission').set(NS + 'protectionLevel', '0x2')
        self.assertIn(name, self.verify(root))
        root.find('permission').set(NS + 'protectionLevel', '0x12')
        with self.assertRaises(ManifestFailure):
            self.verify(root)

    def test_exported_provider_rejected(self):
        root = self.fixture()
        ET.SubElement(root.find('application'), 'provider', {NS + 'name': '.UnexpectedProvider', NS + 'exported': 'true'})
        with self.assertRaises(ManifestFailure):
            self.verify(root)

    def test_backup_disabled_and_linked(self):
        root = self.fixture()
        root.find('application').set(NS + 'allowBackup', 'true')
        with self.assertRaises(ManifestFailure):
            self.verify(root)

    def test_binary_resource_identity_and_alternate_config(self):
        dump = (f"Package name={PACKAGE} id=7f\n"
                "  type xml id=01 entryCount=2\n"
                "    resource 0x7f010000 xml/lifeos_backup_rules\n"
                "      () (file) res/xml/lifeos_backup_rules.xml type=XML\n"
                "    resource 0x7f010001 xml/lifeos_data_extraction_rules\n"
                "      () (file) res/xml/lifeos_data_extraction_rules.xml type=XML\n")
        refs = backup_resource_refs(dump)
        root = self.fixture()
        app = root.find('application')
        app.set(NS + 'fullBackupContent', '@ref/0x7f010000')
        app.set(NS + 'dataExtractionRules', '@ref/0x7f010001')
        self.assertEqual(check_manifest(ET.tostring(root, encoding='unicode'), 'debug', refs), {'android.permission.INTERNET'})
        app.set(NS + 'fullBackupContent', '@ref/0x7f010001')
        with self.assertRaises(ManifestFailure):
            check_manifest(ET.tostring(root, encoding='unicode'), 'debug', refs)
        with self.assertRaises(ManifestFailure):
            backup_resource_refs(dump + '      (v31) (file) res/xml-v31/unsafe.xml type=XML\n')

    def test_packaged_backup_rule_policy_fixtures(self):
        res = ROOT / 'android/app/src/main/res/xml'
        legacy = (res / 'lifeos_backup_rules.xml').read_text()
        modern = (res / 'lifeos_data_extraction_rules.xml').read_text()
        check_backup_rules(legacy, modern)
        with self.assertRaises(ManifestFailure):
            check_backup_rules(legacy, modern.replace('<exclude domain="root" path="." />', '', 1))
