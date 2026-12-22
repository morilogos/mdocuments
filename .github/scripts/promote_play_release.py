#!/usr/bin/env python3
"""Promote the latest completed alpha App Bundle to Google Play production."""

import argparse
import json
import os
import sys
from urllib.error import HTTPError
from urllib.request import Request, urlopen

PACKAGE_NAME = "uz.freyzan.mdocumentsmanager"
API_ROOT = f"https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{PACKAGE_NAME}"


def promotion_release(source_track: dict, target_track: dict, version_code: int) -> dict:
    """Select one tested bundle without replacing a pending production release."""
    if version_code <= 0:
        raise ValueError("versionCode must be positive")

    completed = [
        release
        for release in source_track.get("releases", [])
        if release.get("status") == "completed"
    ]
    matching = [
        release
        for release in completed
        if str(version_code) in release.get("versionCodes", [])
    ]
    if len(matching) != 1 or len(matching[0]["versionCodes"]) != 1:
        raise ValueError("versionCode must identify one completed alpha release with one bundle")

    latest_alpha = max(
        (int(code) for release in completed for code in release.get("versionCodes", [])),
        default=0,
    )
    if version_code != latest_alpha:
        raise ValueError(f"versionCode {version_code} is not the latest completed alpha bundle")

    target_releases = target_track.get("releases", [])
    pending = [
        release.get("status")
        for release in target_releases
        if release.get("status") != "completed"
    ]
    if pending:
        raise ValueError(f"production has releases needing manual review: {', '.join(pending)}")

    latest_production = max(
        (int(code) for release in target_releases for code in release.get("versionCodes", [])),
        default=0,
    )
    if version_code <= latest_production:
        raise ValueError(f"versionCode {version_code} must exceed production {latest_production}")

    source = matching[0]
    release = {"versionCodes": [str(version_code)], "status": "completed"}
    for field in ("name", "releaseNotes"):
        if field in source:
            release[field] = source[field]
    return release


def access_token(service_account_json: str) -> str:
    from google.auth.transport.requests import Request as GoogleRequest
    from google.oauth2 import service_account

    credentials = service_account.Credentials.from_service_account_info(
        json.loads(service_account_json),
        scopes=["https://www.googleapis.com/auth/androidpublisher"],
    )
    credentials.refresh(GoogleRequest())
    return credentials.token


def api_request(token: str, method: str, url: str, body: dict | None = None,
                allow_not_found: bool = False) -> dict:
    data = json.dumps(body).encode() if body is not None else None
    request = Request(
        url,
        data=data,
        method=method,
        headers={
            "Authorization": f"Bearer {token}",
            "Content-Type": "application/json",
        },
    )
    try:
        with urlopen(request, timeout=30) as response:
            return json.load(response)
    except HTTPError as error:
        if allow_not_found and error.code == 404:
            return {"releases": []}
        detail = error.read(2048).decode(errors="replace")
        raise RuntimeError(f"Google Play API {method} failed ({error.code}): {detail}") from error


def promote(version_code: int, service_account_json: str) -> None:
    token = access_token(service_account_json)
    edit = api_request(token, "POST", f"{API_ROOT}/edits", {})
    edit_url = f"{API_ROOT}/edits/{edit['id']}"
    alpha = api_request(token, "GET", f"{edit_url}/tracks/alpha")
    production = api_request(
        token, "GET", f"{edit_url}/tracks/production", allow_not_found=True
    )
    release = promotion_release(alpha, production, version_code)
    api_request(
        token,
        "PUT",
        f"{edit_url}/tracks/production",
        {"track": "production", "releases": [release]},
    )
    api_request(
        token,
        "POST",
        f"{edit_url}:commit?changesInReviewBehavior=ERROR_IF_IN_REVIEW",
    )
    print(f"Promoted alpha versionCode {version_code} to production")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("version_code", type=int)
    args = parser.parse_args()
    service_account_json = os.environ.get("PLAY_SERVICE_ACCOUNT_JSON")
    if not service_account_json:
        parser.error("PLAY_SERVICE_ACCOUNT_JSON is required")
    try:
        promote(args.version_code, service_account_json)
    except (KeyError, ValueError, RuntimeError) as error:
        print(f"Promotion failed: {error}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
