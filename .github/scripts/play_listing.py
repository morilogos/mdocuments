#!/usr/bin/env python3
"""Check metadata/android and sync it to the Google Play store listing."""

import argparse
import hashlib
import json
import os
import struct
import sys
from dataclasses import dataclass, field
from pathlib import Path
from urllib.error import HTTPError
from urllib.request import Request, urlopen

PACKAGE_NAME = "uz.freyzan.mdocumentsmanager"
API_ROOT = f"https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{PACKAGE_NAME}"
UPLOAD_ROOT = f"https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications/{PACKAGE_NAME}"
DEFAULT_ROOT = Path(__file__).resolve().parents[2] / "metadata" / "android"

LANGUAGES = ("en-US", "ru-RU")
TEXT_LIMITS = {
    "title": 30,
    "shortDescription": 80,
    "fullDescription": 4000,
}
TEXT_FILES = {
    "title": "title.txt",
    "shortDescription": "short_description.txt",
    "fullDescription": "full_description.txt",
}
SHARED_IMAGES = {"icon": "icon.png", "featureGraphic": "featureGraphic.png"}
SCREENSHOTS = "phoneScreenshots"
MIB = 1024 * 1024


@dataclass(frozen=True)
class Png:
    width: int
    height: int
    has_alpha: bool
    size: int

    @classmethod
    def read(cls, path: Path) -> "Png":
        data = path.read_bytes()
        if data[:8] != b"\x89PNG\r\n\x1a\n" or data[12:16] != b"IHDR":
            raise ValueError(f"{path.name} is not a PNG image")
        width, height = struct.unpack(">II", data[16:24])
        color_type = data[25]
        return cls(width, height, color_type in (4, 6), len(data))


@dataclass(frozen=True)
class Image:
    path: Path

    @property
    def sha256(self) -> str:
        return hashlib.sha256(self.path.read_bytes()).hexdigest()


@dataclass
class Listing:
    language: str
    texts: dict[str, str]
    images: dict[str, list[Image]] = field(default_factory=dict)


@dataclass(frozen=True)
class Change:
    language: str
    kind: str

    def describe(self) -> str:
        return f"{self.language}: {self.kind}"


def load(root: Path) -> list[Listing]:
    listings = []
    for language in LANGUAGES:
        folder = root / language
        texts = {}
        for key, name in TEXT_FILES.items():
            path = folder / name
            texts[key] = path.read_text(encoding="utf-8").strip() if path.exists() else ""
        images = {
            image_type: [Image(root / "images" / name)]
            for image_type, name in SHARED_IMAGES.items()
        }
        images[SCREENSHOTS] = [
            Image(path) for path in sorted((folder / "images" / SCREENSHOTS).glob("*.png"))
        ]
        listings.append(Listing(language, texts, images))
    return listings


def problems(root: Path) -> list[str]:
    found = []
    extra = sorted(
        path.name
        for path in root.iterdir()
        if path.is_dir() and path.name not in (*LANGUAGES, "images")
    )
    if extra:
        found.append(f"unsupported language folders: {', '.join(extra)}")
    for listing in load(root):
        for key, limit in TEXT_LIMITS.items():
            text = listing.texts[key]
            if not text:
                found.append(f"{listing.language}: {TEXT_FILES[key]} is missing or empty")
            elif len(text) > limit:
                found.append(
                    f"{listing.language}: {TEXT_FILES[key]} has {len(text)} characters, limit {limit}"
                )
        screenshots = listing.images[SCREENSHOTS]
        if not 2 <= len(screenshots) <= 8:
            found.append(f"{listing.language}: needs 2-8 phone screenshots, has {len(screenshots)}")
        for image in screenshots:
            found.extend(f"{listing.language}: {issue}" for issue in _screenshot_issues(image.path))
    found.extend(_shared_issues(root / "images"))
    return found


def _shared_issues(folder: Path) -> list[str]:
    icon_path = folder / SHARED_IMAGES["icon"]
    graphic_path = folder / SHARED_IMAGES["featureGraphic"]
    issues = []
    for path in (icon_path, graphic_path):
        if not path.exists():
            issues.append(f"images/{path.name} is missing")
    if issues:
        return issues
    icon = Png.read(icon_path)
    if (icon.width, icon.height) != (512, 512) or icon.size > MIB:
        issues.append("images/icon.png must be a 512x512 PNG up to 1 MB")
    graphic = Png.read(graphic_path)
    if (graphic.width, graphic.height) != (1024, 500) or graphic.has_alpha:
        issues.append("images/featureGraphic.png must be a 1024x500 PNG without alpha")
    return issues


def _screenshot_issues(path: Path) -> list[str]:
    try:
        image = Png.read(path)
    except ValueError as error:
        return [str(error)]
    issues = []
    short, long = sorted((image.width, image.height))
    if short < 320 or long > 3840 or long > 2 * short:
        issues.append(f"{path.name} is {image.width}x{image.height}: sides 320-3840 px, at most 2:1")
    if image.has_alpha:
        issues.append(f"{path.name} must not have an alpha channel")
    if image.size > 8 * MIB:
        issues.append(f"{path.name} is larger than 8 MB")
    return issues


class PlayApi:
    def __init__(self, token: str):
        self.token = token

    def call(self, method: str, url: str, body: dict | bytes | None = None,
             content_type: str = "application/json") -> dict:
        data = json.dumps(body).encode() if isinstance(body, dict) else body
        request = Request(
            url,
            data=data,
            method=method,
            headers={"Authorization": f"Bearer {self.token}", "Content-Type": content_type},
        )
        try:
            with urlopen(request, timeout=120) as response:
                payload = response.read()
                return json.loads(payload) if payload else {}
        except HTTPError as error:
            detail = error.read(2048).decode(errors="replace")
            raise RuntimeError(f"Google Play API {method} failed ({error.code}): {detail}") from error


class Edit:
    def __init__(self, api: PlayApi):
        self.api = api
        self.id = api.call("POST", f"{API_ROOT}/edits", {})["id"]
        self.url = f"{API_ROOT}/edits/{self.id}"

    def listing(self, language: str) -> dict:
        return self._get_or_empty(f"{self.url}/listings/{language}")

    def put_listing(self, language: str, texts: dict[str, str]) -> None:
        self.api.call("PUT", f"{self.url}/listings/{language}", {"language": language, **texts})

    def image_hashes(self, language: str, image_type: str) -> list[str]:
        images = self._get_or_empty(f"{self.url}/listings/{language}/{image_type}")
        return [image.get("sha256", "") for image in images.get("images", [])]

    def _get_or_empty(self, url: str) -> dict:
        try:
            return self.api.call("GET", url)
        except RuntimeError as error:
            if "(404)" in str(error):
                return {}
            raise

    def replace_images(self, language: str, image_type: str, images: list[Image]) -> None:
        self.api.call("DELETE", f"{self.url}/listings/{language}/{image_type}")
        for image in images:
            self.api.call(
                "POST",
                f"{UPLOAD_ROOT}/edits/{self.id}/listings/{language}/{image_type}?uploadType=media",
                image.path.read_bytes(),
                content_type="image/png",
            )

    def commit(self) -> bool:
        url = f"{self.url}:commit?changesInReviewBehavior=ERROR_IF_IN_REVIEW"
        try:
            self.api.call("POST", url)
            return True
        except RuntimeError as error:
            if "changesNotSentForReview" not in str(error):
                raise
        self.api.call("POST", f"{url}&changesNotSentForReview=true")
        return False

    def discard(self) -> None:
        self.api.call("DELETE", self.url)


def pending_changes(listing: Listing, remote_texts: dict, remote_images) -> list[Change]:
    changes = []
    if any(remote_texts.get(key, "") != value for key, value in listing.texts.items()):
        changes.append(Change(listing.language, "texts"))
    for image_type, images in listing.images.items():
        if remote_images(image_type) != [image.sha256 for image in images]:
            changes.append(Change(listing.language, image_type))
    return changes


def sync(root: Path, api: PlayApi, dry_run: bool) -> list[Change]:
    edit = Edit(api)
    applied = []
    try:
        for listing in load(root):
            remote = edit.listing(listing.language)
            changes = pending_changes(
                listing,
                remote,
                lambda image_type, language=listing.language: edit.image_hashes(language, image_type),
            )
            for change in changes:
                print(f"changed {change.describe()}")
                if dry_run:
                    continue
                if change.kind == "texts":
                    edit.put_listing(listing.language, listing.texts)
                else:
                    edit.replace_images(listing.language, change.kind, listing.images[change.kind])
            applied.extend(changes)
        if not applied or dry_run:
            edit.discard()
            print("Store listing is up to date" if not applied else "Dry run: nothing sent")
            return applied
        if edit.commit():
            print("Store listing changes sent for review")
        else:
            print("::notice::Store listing changes saved. Send them for review in Play Console → Publishing overview.")
        return applied
    except BaseException:
        edit.discard()
        raise


def access_token(service_account_json: str) -> str:
    from google.auth.transport.requests import Request as GoogleRequest
    from google.oauth2 import service_account

    credentials = service_account.Credentials.from_service_account_info(
        json.loads(service_account_json),
        scopes=["https://www.googleapis.com/auth/androidpublisher"],
    )
    credentials.refresh(GoogleRequest())
    return credentials.token


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=("check", "sync"))
    parser.add_argument("--root", type=Path, default=DEFAULT_ROOT)
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()

    found = problems(args.root)
    for problem in found:
        print(f"::error::{problem}")
    if found:
        sys.exit(1)
    if args.command == "check":
        print("Store listing metadata is valid")
        return

    service_account_json = os.environ.get("PLAY_SERVICE_ACCOUNT_JSON")
    if not service_account_json:
        parser.error("PLAY_SERVICE_ACCOUNT_JSON is required")
    try:
        sync(args.root, PlayApi(access_token(service_account_json)), args.dry_run)
    except (KeyError, RuntimeError) as error:
        print(f"Store listing sync failed: {error}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
