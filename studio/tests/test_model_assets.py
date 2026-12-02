"""Asset-install and release tests use tiny, explicitly fake checkpoints."""
import hashlib
from pathlib import Path
import tempfile
import unittest
from unittest import mock
import zipfile

import build_release
import model_assets as assets


class AssetTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.root = Path(self.directory.name)
        self.source = self.root / "source"
        self.source.mkdir()
        self.checkpoint = b"TEST FIXTURE: not CT2 weights"
        self.digest = hashlib.sha256(self.checkpoint).hexdigest()
        self.patch = mock.patch.object(assets, "CHECKPOINT_SHA", self.digest)
        self.patch.start()
        path = self.source / assets.CHECKPOINT
        path.parent.mkdir(parents=True)
        path.write_bytes(self.checkpoint)
        lines = []
        for name in sorted(assets.REQUIRED):
            path = self.source / assets.ASSETS / name
            path.parent.mkdir(parents=True, exist_ok=True)
            data = ("test-only " + name).encode()
            path.write_bytes(data)
            lines.append(hashlib.sha256(data).hexdigest() + "  " + name)
        (self.source / assets.ASSETS / "SHA256SUMS").write_text("\n".join(lines) + "\n")

    def tearDown(self):
        self.patch.stop()
        self.directory.cleanup()

    def make_archive(self):
        path = self.root / "model.zip"
        result = assets.export_assets(self.source, path)
        return path, result

    def test_round_trip_install_and_idempotence(self):
        archive, result = self.make_archive()
        target = self.root / "installed"
        installed = assets.install_assets(archive, target, result["sha256"])
        self.assertEqual(installed["installed_files"], len(assets.REQUIRED) + 2)
        self.assertEqual((target / assets.CHECKPOINT).read_bytes(), self.checkpoint)
        self.assertEqual(assets.install_assets(archive, target)["installed_files"], 0)

    def test_wrong_checkpoint_refuses_export(self):
        (self.source / assets.CHECKPOINT).write_bytes(b"incorrect")
        with self.assertRaisesRegex(ValueError, "SHA-256 mismatch"):
            assets.export_assets(self.source, self.root / "bad.zip")
        self.assertFalse((self.root / "bad.zip").exists())

    def test_checkpoint_only_install_and_idempotence(self):
        target = self.root / "checkpoint-only"
        result = assets.install_checkpoint(self.source / assets.CHECKPOINT, target)
        self.assertTrue(result["installed"])
        self.assertEqual((target / assets.CHECKPOINT).read_bytes(), self.checkpoint)
        self.assertFalse(assets.install_checkpoint(self.source / assets.CHECKPOINT, target)["installed"])

    def test_checkpoint_only_rejects_bad_weights_and_preserves_existing(self):
        target = self.root / "checkpoint-only"
        bad = self.root / "wrong.ckpt"
        bad.write_bytes(b"not the pinned checkpoint")
        with self.assertRaisesRegex(ValueError, "does not match"):
            assets.install_checkpoint(bad, target)
        self.assertFalse(target.exists())
        existing = target / assets.CHECKPOINT
        existing.parent.mkdir(parents=True)
        existing.write_bytes(b"keep")
        with self.assertRaisesRegex(ValueError, "nothing was replaced"):
            assets.install_checkpoint(self.source / assets.CHECKPOINT, target)
        self.assertEqual(existing.read_bytes(), b"keep")

    def test_bad_bundle_checksum_prevents_install(self):
        archive, _ = self.make_archive()
        target = self.root / "installed"
        with self.assertRaisesRegex(ValueError, "published SHA-256"):
            assets.install_assets(archive, target, "0" * 64)
        self.assertFalse(target.exists())

    def test_conflict_does_not_replace_or_add_assets(self):
        archive, _ = self.make_archive()
        target = self.root / "installed"
        conflict = target / assets.CHECKPOINT
        conflict.parent.mkdir(parents=True)
        conflict.write_bytes(b"keep existing unrelated checkpoint")
        with self.assertRaisesRegex(ValueError, "nothing was replaced"):
            assets.install_assets(archive, target)
        self.assertEqual(conflict.read_bytes(), b"keep existing unrelated checkpoint")
        self.assertFalse((target / assets.ASSETS).exists())
        self.assertFalse((target / ".ct2-assets-install.lock").exists())

    def test_archive_path_traversal_is_rejected(self):
        archive = self.root / "evil.zip"
        with zipfile.ZipFile(archive, "w") as output:
            output.writestr("../escaped.txt", "bad")
        with self.assertRaisesRegex(ValueError, "Invalid asset path"):
            assets.install_assets(archive, self.root / "installed")
        self.assertFalse((self.root / "escaped.txt").exists())

    def test_unmanifested_file_is_rejected(self):
        archive, _ = self.make_archive()
        with zipfile.ZipFile(archive, "a") as output:
            output.writestr(assets.ASSETS + "/extra.py", "unexpected")
        with self.assertRaisesRegex(ValueError, "do not match"):
            assets.install_assets(archive, self.root / "installed")

    def test_manifest_case_collision_is_rejected(self):
        digest = "0" * 64
        with self.assertRaisesRegex(ValueError, "Duplicate"):
            assets.parse_manifest((digest + "  source/A.json\n" + digest + "  source/a.json\n").encode())

    def test_install_rolls_back_its_new_links_on_failure(self):
        archive, _ = self.make_archive()
        target = self.root / "installed"
        actual_link = assets.os.link
        calls = []
        def link(source, destination):
            calls.append(destination)
            if len(calls) == 2:
                raise OSError("simulated disk failure")
            return actual_link(source, destination)
        with mock.patch.object(assets.os, "link", side_effect=link):
            with self.assertRaisesRegex(OSError, "simulated disk failure"):
                assets.install_assets(archive, target)
        self.assertFalse(any(path.is_file() for path in target.rglob("*")))


class ReleaseTests(unittest.TestCase):
    def test_release_is_reproducible_and_excludes_private_files(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            source = root / "source"
            for name in build_release.FILES:
                path = source / name
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(("fixture:" + name).encode())
            (source / ".env").write_text("PRIVATE=do-not-package")
            (source / "BUILD_INFO.json").write_text("old-build")
            (source / "SHA256SUMS").write_text("stale-checksum")
            tests = source / "tests"
            tests.mkdir()
            (tests / "test_example.py").write_text("test fixture")
            (tests / "credentials.txt").write_text("private")
            first, digest1 = build_release.build(root / "first", source)
            second, digest2 = build_release.build(root / "second", source)
            self.assertEqual(digest1, digest2)
            self.assertEqual(first.read_bytes(), second.read_bytes())
            with zipfile.ZipFile(first) as archive:
                names = archive.namelist()
                self.assertNotIn("ct2-studio/.env", names)
                self.assertNotIn("ct2-studio/BUILD_INFO.json", names)
                self.assertNotIn("ct2-studio/tests/credentials.txt", names)
                self.assertIn("ct2-studio/tests/test_example.py", names)
                self.assertNotEqual(archive.read("ct2-studio/SHA256SUMS"), b"stale-checksum")


if __name__ == "__main__":
    unittest.main()
