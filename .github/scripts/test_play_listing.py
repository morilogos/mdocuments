import struct
import tempfile
import unittest
import zlib
from pathlib import Path

import play_listing


def png(path: Path, width: int, height: int, alpha: bool = False) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    header = struct.pack(">IIBBBBB", width, height, 8, 6 if alpha else 2, 0, 0, 0)
    chunk = b"IHDR" + header
    path.write_bytes(
        b"\x89PNG\r\n\x1a\n"
        + struct.pack(">I", len(header))
        + chunk
        + struct.pack(">I", zlib.crc32(chunk))
    )


class FakeEdit:
    def __init__(self, listings, hashes):
        self.listings = listings
        self.hashes = hashes
        self.calls = []
        self.committed = False
        self.discarded = False

    def listing(self, language):
        return self.listings.get(language, {})

    def image_hashes(self, language, image_type):
        return self.hashes.get((language, image_type), [])

    def put_listing(self, language, texts):
        self.calls.append((language, "texts"))

    def replace_images(self, language, image_type, images):
        self.calls.append((language, image_type, len(images)))

    def commit(self):
        self.committed = True
        return True

    def discard(self):
        self.discarded = True


class MissingListingApi:
    def __init__(self):
        self.calls = []

    def call(self, method, url, body=None, content_type="application/json"):
        self.calls.append((method, url))
        if method == "POST" and url.endswith("/edits"):
            return {"id": "edit-1"}
        if method == "GET" and "/listings/en-US" in url:
            raise RuntimeError(
                "Google Play API GET failed (404): Listing for language 'en-US' not found."
            )
        return {}


class PlayListingTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        png(self.root / "images/icon.png", 512, 512, alpha=True)
        png(self.root / "images/featureGraphic.png", 1024, 500)
        for language in play_listing.LANGUAGES:
            folder = self.root / language
            folder.mkdir()
            (folder / "title.txt").write_text("MDocuments\n")
            (folder / "short_description.txt").write_text("Reader\n")
            (folder / "full_description.txt").write_text("Reads documents.\n")
            for name in ("01_home.png", "02_reader.png"):
                png(folder / "images/phoneScreenshots" / name, 720, 1440)

    def tearDown(self):
        self.temp.cleanup()

    def remote(self):
        listings = {
            listing.language: dict(listing.texts) for listing in play_listing.load(self.root)
        }
        hashes = {
            (listing.language, image_type): [image.sha256 for image in images]
            for listing in play_listing.load(self.root)
            for image_type, images in listing.images.items()
        }
        return listings, hashes

    def run_sync(self, edit):
        original = play_listing.Edit
        play_listing.Edit = lambda api: edit
        try:
            return play_listing.sync(self.root, api=None, dry_run=False)
        finally:
            play_listing.Edit = original

    def test_valid_metadata_has_no_problems(self):
        self.assertEqual(play_listing.problems(self.root), [])

    def test_reports_listing_play_would_reject(self):
        (self.root / "en-US/short_description.txt").write_text("x" * 81)
        (self.root / "ru-RU/title.txt").write_text("")
        png(self.root / "ru-RU/images/phoneScreenshots/03_wide.png", 3000, 720, alpha=True)
        png(self.root / "images/featureGraphic.png", 1024, 500, alpha=True)
        (self.root / "uz").mkdir()

        found = "\n".join(play_listing.problems(self.root))

        self.assertIn("unsupported language folders: uz", found)
        self.assertIn("en-US: short_description.txt has 81 characters, limit 80", found)
        self.assertIn("ru-RU: title.txt is missing or empty", found)
        self.assertIn("03_wide.png is 3000x720", found)
        self.assertIn("03_wide.png must not have an alpha channel", found)
        self.assertIn("featureGraphic.png must be a 1024x500 PNG without alpha", found)

    def test_unchanged_listing_is_not_sent_for_review(self):
        edit = FakeEdit(*self.remote())

        self.assertEqual(self.run_sync(edit), [])
        self.assertEqual(edit.calls, [])
        self.assertFalse(edit.committed)
        self.assertTrue(edit.discarded)

    def test_uploads_only_what_changed(self):
        listings, hashes = self.remote()
        listings["ru-RU"]["fullDescription"] = "Старое описание"
        hashes[("en-US", "phoneScreenshots")] = ["old"]
        edit = FakeEdit(listings, hashes)

        changes = self.run_sync(edit)

        self.assertEqual(
            [change.describe() for change in changes],
            ["en-US: phoneScreenshots", "ru-RU: texts"],
        )
        self.assertEqual(edit.calls, [("en-US", "phoneScreenshots", 2), ("ru-RU", "texts")])
        self.assertTrue(edit.committed)

    def test_language_missing_on_play_is_created_with_its_images(self):
        api = MissingListingApi()
        edit = play_listing.Edit(api)

        changes = self.run_sync(edit)

        en_us = [change.kind for change in changes if change.language == "en-US"]
        self.assertEqual(en_us[0], "texts")
        self.assertIn("phoneScreenshots", en_us)
        self.assertIn(("PUT", f"{edit.url}/listings/en-US"), api.calls)


if __name__ == "__main__":
    unittest.main()
