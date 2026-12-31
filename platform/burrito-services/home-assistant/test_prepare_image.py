import hashlib
import io
import json
import lzma
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest import TestCase
from unittest.mock import patch
from urllib.request import Request

from prepare_image import ReleaseRedirect, prepare


class ImagePreparation(TestCase):
    def setUp(self) -> None:
        work = Path(self.enterContext(TemporaryDirectory()))
        self.manifest = work / "image.json"
        self.destination = work / "destination"
        self.destination.mkdir()
        self.disk = b"fixture disk image"
        self.archive = lzma.compress(self.disk)
        self.pin = {
            "version": "19.0",
            "archive_bytes": len(self.archive),
            "qcow2_bytes": len(self.disk),
            "archive_sha256": hashlib.sha256(self.archive).hexdigest(),
            "qcow2_sha256": hashlib.sha256(self.disk).hexdigest(),
        }
        self.download = self.enterContext(patch("prepare_image.build_opener")).return_value.open

    def test_plan_needs_neither_image_nor_network(self) -> None:
        prepare("plan", self.manifest, self.destination)
        self.download.assert_not_called()
        self.assertEqual(list(self.destination.iterdir()), [])

    def test_apply_publishes_only_the_verified_disk(self) -> None:
        self.manifest.write_text(json.dumps(self.pin))
        self.download.return_value = io.BytesIO(self.archive)
        prepare("apply", self.manifest, self.destination)

        (image,) = self.destination.iterdir()
        self.assertEqual(image.name, "haos_ova-19.0.qcow2")
        self.assertEqual(image.read_bytes(), self.disk)
        self.assertEqual(image.stat().st_mtime, 0)
        url = self.download.call_args.args[0]
        self.assertEqual(
            url, "https://github.com/home-assistant/operating-system/releases/download/19.0/haos_ova-19.0.qcow2.xz"
        )

    def test_archive_digest_is_checked_before_extracting(self) -> None:
        self.manifest.write_text(json.dumps(self.pin))
        self.download.return_value = io.BytesIO(b"0" * len(self.archive))
        with self.assertRaisesRegex(ValueError, r"qcow2\.xz: SHA-256"):
            prepare("apply", self.manifest, self.destination)
        self.assertEqual(list(self.destination.iterdir()), [])

    def test_wrong_extracted_digest_is_never_published(self) -> None:
        self.pin["qcow2_sha256"] = "0" * 64
        self.manifest.write_text(json.dumps(self.pin))
        self.download.return_value = io.BytesIO(self.archive)
        with self.assertRaisesRegex(ValueError, r"qcow2: SHA-256"):
            prepare("apply", self.manifest, self.destination)
        self.assertEqual(list(self.destination.iterdir()), [])

    def test_archive_larger_than_pin_is_never_published(self) -> None:
        self.manifest.write_text(json.dumps(self.pin))
        self.download.return_value = io.BytesIO(self.archive + b"0")
        with self.assertRaisesRegex(ValueError, r"qcow2\.xz: expected \d+ bytes, got at least \d+"):
            prepare("apply", self.manifest, self.destination)
        self.assertEqual(list(self.destination.iterdir()), [])


class ReleaseRedirects(TestCase):
    def test_only_approved_https_origins(self) -> None:
        handler = ReleaseRedirect()
        request = Request("https://github.com/home-assistant/operating-system/")
        release_asset = "https://release-assets.githubusercontent.com/asset"
        self.assertEqual(handler.redirect_request(request, None, 302, "", {}, release_asset).full_url, release_asset)
        for redirect in ("http://release-assets.githubusercontent.com/asset", "https://example.invalid/asset"):
            with self.subTest(redirect=redirect), self.assertRaisesRegex(ValueError, "Unapproved release redirect"):
                handler.redirect_request(request, None, 302, "", {}, redirect)
