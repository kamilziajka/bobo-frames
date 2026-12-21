import argparse
import re
import subprocess
import sys
import zipfile
from pathlib import Path

ADDON = "BoboFrames"
TOC = "BoboFrames.toc"
FILES = ["BoboFrames.toc", "LICENSE", "Libs/Ace3-LICENSE.txt", "Core.lua", "Log.lua", "Errors.lua", "Api.lua"]
FOLDERS = ["Engine", "App", "Libs", "Media"]
ROOT = Path(__file__).resolve().parent.parent


def fail(message):
    sys.exit("build failed: " + message)


def toc_version():
    match = re.search(r"^## Version: (\d+\.\d+\.\d+)\s*$", (ROOT / TOC).read_text(encoding="utf-8"), re.M)
    if not match:
        fail(TOC + " has no '## Version: X.Y.Z' line")
    return match.group(1)


def toc_files():
    lines = (ROOT / TOC).read_text(encoding="utf-8").splitlines()
    return [line.strip().replace("\\", "/") for line in lines if line.strip() and not line.startswith("#")]


def tracked_files():
    output = subprocess.run(
        ["git", "ls-files", "-z", "--", *FILES, *FOLDERS],
        cwd=ROOT, check=True, capture_output=True, text=True,
    ).stdout
    return sorted(name for name in output.split("\0") if name)


def main():
    parser = argparse.ArgumentParser(description="Build the addon zip.")
    parser.add_argument("--tag", help="release tag such as v0.1.0, must match the TOC version")
    parser.add_argument("--out", default="dist", help="output folder")
    args = parser.parse_args()

    version = toc_version()
    if args.tag is not None and args.tag != "v" + version:
        fail(f"tag {args.tag} does not match '## Version: {version}' in {TOC}")

    files = tracked_files()
    missing = [name for name in FILES if name not in files]
    missing += [name for name in toc_files() if name not in files]
    if missing:
        fail("not tracked by git or not on the allow list: " + ", ".join(missing))

    out = ROOT / args.out
    out.mkdir(parents=True, exist_ok=True)
    target = out / f"{ADDON}-{version}.zip"
    with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED) as archive:
        for name in files:
            info = zipfile.ZipInfo(f"{ADDON}/{name}", (1980, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            info.external_attr = 0o644 << 16
            archive.writestr(info, (ROOT / name).read_bytes())

    print(f"{target.relative_to(ROOT).as_posix()}: {len(files)} files")


if __name__ == "__main__":
    main()
