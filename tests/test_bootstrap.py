import os
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from tools import bootstrap


class BootstrapTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.original = {"LifeOS_PRD.md": "PRD", "DEVELOPMENT_TRACKER.md": "Tracker", "README.md": "Readme", ".gitignore": "rules"}
        for name, contents in self.original.items():
            (self.root / name).write_text(contents)

    def assert_specs_preserved(self):
        for name, contents in self.original.items():
            self.assertEqual((self.root / name).read_text(), contents)

    def fake_generator(self, args, check):
        self.assertTrue(check)
        self.assertIn("--empty", args)
        self.assertIn("--no-pub", args)
        self.assertIn("--platforms=android", args)
        stage = Path(args[-1])
        (stage / "android").mkdir(parents=True)
        (stage / "android" / "local.properties").write_text("sdk.dir=private")
        (stage / "android" / "build.gradle.kts").write_text("// generated")
        (stage / "lib").mkdir()
        (stage / "lib" / "main.dart").write_text("void main() {}")
        (stage / "pubspec.yaml").write_text("name: lifeos")
        (stage / "README.md").write_text("sample readme")
        (stage / ".gitignore").write_text("sample rules")

    @patch("tools.bootstrap.sdk_directory", return_value=None)
    @patch("tools.bootstrap.shutil.which", return_value="/synthetic/tool")
    def test_jre_only_java_home_is_blocked(self, which, sdk):
        fake_bin = self.root / "jdk" / "bin"
        fake_bin.mkdir(parents=True)
        exe = ".exe" if os.name == "nt" else ""
        java = fake_bin / ("java" + exe)
        java.touch(mode=0o755)
        with patch.dict(os.environ, {"JAVA_HOME": str(fake_bin.parent)}):
            found, missing = bootstrap.inventory()
            self.assertEqual(found["java"], str(java))
            self.assertNotIn("javac", found)
            self.assertTrue(any(name.startswith("javac") for name in missing))
            javac = fake_bin / ("javac" + exe)
            javac.touch(mode=0o755)
            found, missing = bootstrap.inventory()
            self.assertEqual(found["javac"], str(javac))
            self.assertFalse(any(name.startswith("javac") for name in missing))

    @patch("tools.bootstrap.subprocess.run")
    def test_success_preserves_specs_and_excludes_local_properties(self, run):
        run.side_effect = self.fake_generator
        bootstrap.generate(self.root, "com.example", "flutter")
        self.assertTrue((self.root / "lib" / "main.dart").is_file())
        self.assertTrue((self.root / "android" / "build.gradle.kts").is_file())
        self.assertFalse((self.root / "android" / "local.properties").exists())
        self.assert_specs_preserved()

    @patch("tools.bootstrap.subprocess.run")
    def test_existing_lib_blocks_generation(self, run):
        (self.root / "lib").mkdir()
        with self.assertRaises(bootstrap.BootstrapError):
            bootstrap.generate(self.root, "com.example", "flutter")
        run.assert_not_called()
        self.assert_specs_preserved()

    @patch("tools.bootstrap.subprocess.run")
    def test_invalid_org_blocks_generation(self, run):
        with self.assertRaises(bootstrap.BootstrapError):
            bootstrap.generate(self.root, "com.Example;bad", "flutter")
        run.assert_not_called()

    @patch("tools.bootstrap.subprocess.run")
    def test_generator_failure_leaves_repository_unchanged(self, run):
        run.side_effect = subprocess.CalledProcessError(1, ["flutter", "create"])
        with self.assertRaises(subprocess.CalledProcessError):
            bootstrap.generate(self.root, "com.example", "flutter")
        self.assertEqual(set(p.name for p in self.root.iterdir()), set(self.original))
        self.assert_specs_preserved()

    @patch("tools.bootstrap.subprocess.run")
    def test_incomplete_output_leaves_repository_unchanged(self, run):
        with self.assertRaises(bootstrap.BootstrapError):
            bootstrap.generate(self.root, "com.example", "flutter")
        self.assertEqual(set(p.name for p in self.root.iterdir()), set(self.original))

    @patch("tools.bootstrap.inventory", return_value=({}, ["flutter", "Android SDK"]))
    @patch("tools.bootstrap.generate")
    def test_missing_tools_report_blocked_without_generation(self, generate, inventory):
        self.assertEqual(bootstrap.main(["init", "--root", str(self.root), "--org", "com.example"]), 2)
        generate.assert_not_called()

    @patch("tools.bootstrap.subprocess.run")
    @patch("tools.bootstrap.shutil.copytree")
    def test_copy_failure_rolls_back_new_paths(self, copytree, run):
        run.side_effect = self.fake_generator
        copytree.side_effect = OSError("synthetic disk error")
        with self.assertRaises(OSError):
            bootstrap.generate(self.root, "com.example", "flutter")
        self.assertEqual(set(p.name for p in self.root.iterdir()), set(self.original))
        self.assert_specs_preserved()


if __name__ == "__main__":
    unittest.main()
