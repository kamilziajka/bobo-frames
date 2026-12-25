import argparse
import json
import os
import re
import sys
import urllib.error
import urllib.request
import uuid
from pathlib import Path

ADDON = "BoboFrames"
API = "https://wow.curseforge.com/api"
ROOT = Path(__file__).resolve().parent.parent


def fail(message):
    sys.exit("upload failed: " + message)


def read(name):
    return (ROOT / name).read_text(encoding="utf-8")


def toc_field(name):
    match = re.search(rf"^## {re.escape(name)}: (.+?)\s*$", read(ADDON + ".toc"), re.M)
    if not match:
        fail(f"{ADDON}.toc has no '## {name}:' line")
    return match.group(1)


def game_version(interface):
    number = int(interface)
    return f"{number // 10000}.{number // 100 % 100}.{number % 100}"


def changelog(version):
    match = re.search(rf"^## {re.escape(version)}\s*\n(.*?)(?=^## |\Z)", read("CHANGELOG.md"), re.M | re.S)
    text = match.group(1).strip() if match else ""
    if not text:
        fail(f"CHANGELOG.md has no text under '## {version}'")
    return text


def request(api, path, token, body=None, content_type=None):
    headers = {"X-Api-Token": token, "User-Agent": "curseforge-upload/1.0"}
    if content_type:
        headers["Content-Type"] = content_type
    try:
        with urllib.request.urlopen(urllib.request.Request(api + path, body, headers), timeout=60) as response:
            return json.load(response)
    except urllib.error.HTTPError as error:
        fail(f"{path} answered {error.code}: {error.read().decode('utf-8', 'replace')[:500]}")
    except (urllib.error.URLError, TimeoutError, ValueError) as error:
        fail(f"{path}: {error}")


def version_ids(known, names):
    ids = []
    for name in names:
        found = [entry["id"] for entry in known if entry["name"] == name]
        if len(found) != 1:
            fail(f"CurseForge lists game version {name} {len(found)} times, expected once")
        ids.append(found[0])
    return ids


def multipart(metadata, archive):
    boundary = uuid.uuid4().hex
    parts = [
        f'--{boundary}\r\nContent-Disposition: form-data; name="metadata"\r\n\r\n{json.dumps(metadata)}\r\n'.encode(),
        f'--{boundary}\r\nContent-Disposition: form-data; name="file"; filename="{archive.name}"\r\n'.encode(),
        b"Content-Type: application/zip\r\n\r\n",
        archive.read_bytes(),
        f"\r\n--{boundary}--\r\n".encode(),
    ]
    return b"".join(parts), "multipart/form-data; boundary=" + boundary


def main():
    parser = argparse.ArgumentParser(description="Upload the addon zip to CurseForge.")
    parser.add_argument("--dist", default="dist", help="folder with the zip")
    parser.add_argument("--api", default=API, help="address of the CurseForge API")
    parser.add_argument("--dry-run", action="store_true", help="print the upload without contacting CurseForge")
    args = parser.parse_args()

    version = toc_field("Version")
    project = toc_field("X-Curse-Project-ID")
    names = [game_version(interface) for interface in toc_field("Interface").split(",")]
    archive = ROOT / args.dist / f"{ADDON}-{version}.zip"
    if not archive.is_file():
        fail(f"{archive} does not exist")
    metadata = {"changelog": changelog(version), "changelogType": "markdown", "releaseType": "release"}

    if args.dry_run:
        print(f"project {project}, file {archive.name}, game versions {', '.join(names)}")
        print(metadata["changelog"])
        return

    token = os.environ.get("CURSEFORGE_TOKEN")
    if not token:
        fail("CURSEFORGE_TOKEN is not set")
    metadata["gameVersions"] = version_ids(request(args.api, "/game/versions", token), names)
    body, content_type = multipart(metadata, archive)
    result = request(args.api, f"/projects/{project}/upload-file", token, body, content_type)
    print(f"uploaded {archive.name} as file {result['id']}")


if __name__ == "__main__":
    main()
