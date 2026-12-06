"""Check the precise app release contract locally, then against GitHub's draft."""
import argparse
import hashlib
import json
import re
from pathlib import Path


def expected_files(tag):
    match = re.fullmatch(r"vesper_media-(v\d+\.\d+\.\d+)", tag)
    if not match:
        raise ValueError(f"Not a Vesper release tag: {tag}")
    prefix = "vesper-" + match[1] + "-"
    suffixes = ["android-arm64-release.apk", "ios-playcover.ipa",
                "ios-unsigned.ipa", "macos-arm64.dmg"]
    for arch in ("x64", "arm64"):
        suffixes.append(f"windows-{arch}.zip")
        suffixes.extend(f"linux-{arch}.{ext}" for ext in ("deb", "rpm", "AppImage"))
    return {prefix + suffix for suffix in suffixes}


def verify(tag, directory, metadata=None):
    payloads = expected_files(tag)
    expected = payloads | {name + ".sha256" for name in payloads}
    actual = {file.name for file in directory.iterdir()}
    if actual != expected:
        raise ValueError(f"Missing: {sorted(expected-actual)}; unexpected: {sorted(actual-expected)}")
    sums = {}
    for name in sorted(expected):
        path = directory / name
        if not path.is_file() or path.is_symlink() or path.stat().st_size == 0:
            raise ValueError(f"Not a nonempty regular file: {name}")
        with path.open("rb") as f:
            sums[name] = hashlib.file_digest(f, "sha256").hexdigest()
    for name in sorted(payloads):
        if (directory / (name + ".sha256")).read_text("ascii").split() != [sums[name], name]:
            raise ValueError(f"Invalid checksum sidecar for {name}")
        print(sums[name], name)
    if metadata is not None:
        if metadata["tagName"] != tag or metadata["isDraft"] is not True:
            raise ValueError("Wrong tag or release already public")
        assets = metadata["assets"]
        if len(assets) != len(expected) or {a["name"] for a in assets} != expected:
            raise ValueError("Incomplete or unexpected GitHub release assets")
        for a in assets:
            name = a["name"]
            if (a["state"] != "uploaded" or a["size"] != (directory / name).stat().st_size
                    or a["digest"] != "sha256:" + sums[name]):
                raise ValueError(f"GitHub asset does not match local package: {name}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tag")
    parser.add_argument("directory", type=Path)
    parser.add_argument("metadata", type=Path, nargs="?")
    args = parser.parse_args()
    verify(args.tag, args.directory, json.loads(args.metadata.read_text()) if args.metadata else None)
