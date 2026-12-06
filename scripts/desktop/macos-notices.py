"""Record exact Homebrew sources/licenses and reject non-relocatable runtime DLLs."""
import json
import plistlib
import re
from pathlib import Path
import shutil
import subprocess
import sys

def run(*args):
    return subprocess.check_output(args, text=True).strip()

app = Path(sys.argv[1])
frameworks = app / "Contents/Frameworks"
notices = app / "Contents/Resources/licenses/Homebrew"
notices.mkdir()
names = ["mpv", *run("brew", "deps", "--installed", "mpv").splitlines()]
records = []
for name in sorted(set(names)):
    prefix = Path(run("brew", "--prefix", name)).resolve()
    if not prefix.exists():
        continue
    dst = notices / name
    dst.mkdir(parents=True, exist_ok=True)
    for f in prefix.iterdir():
        if f.is_file() and (f.name.lower().startswith(("copying", "copyright", "license", "notice")) or f.name == "sbom.spdx.json"):
            shutil.copy2(f, dst / f.name)
    for f in (prefix / "share/licenses").glob("*"):
        shutil.copytree(f, dst / f.name, dirs_exist_ok=True) if f.is_dir() else shutil.copy2(f, dst / f.name)
    formula = prefix / ".brew" / (name.split("/")[-1] + ".rb")
    if formula.is_file():
        shutil.copy2(formula, dst / "formula.rb")
    records.append({"formula":name,"version":prefix.name,"recipe":"https://formulae.brew.sh/formula/"+name})
(notices / "sources.json").write_text(json.dumps(records, indent=2))
# The SDK/Flutter plist floor may be older than the bundled Homebrew bottle.
# Report the true minimum for this distribution, without changing source builds.
info = app / "Contents/Info.plist"
with info.open("rb") as f:
    bundle = plistlib.load(f)
def version(v):
    return tuple(map(int, (v.split(".") + ["0", "0"])[:3]))
minimum = bundle["LSMinimumSystemVersion"]
binaries = [*frameworks.glob("*.dylib"), *(f / f.stem for f in frameworks.glob("*.framework")), app / "Contents/MacOS" / bundle["CFBundleExecutable"]]
for binary in binaries:
    builds = run("xcrun", "vtool", "-arch", "arm64", "-show-build", str(binary))
    for v in re.findall(r"^\s*(?:minos|version) (\d+(?:\.\d+)+)", builds.split("ntools")[0], re.M):
        if version(v) > version(minimum):
            minimum = v
subprocess.run(["plutil", "-replace", "LSMinimumSystemVersion", "-string", minimum, str(info)], check=True)
print("Packaged minimum macOS:", minimum)
for lib in frameworks.glob("*.dylib"):
    for line in run("otool", "-L", str(lib)).splitlines()[1:]:
        path = line.strip().split(" (", 1)[0]
        if not path.startswith(("@loader_path/", "@rpath/", "/usr/lib/", "/System/Library/")):
            raise ValueError(f"{lib.name}: non-relocatable dependency {path}")
subprocess.run([sys.executable, "scripts/desktop/verify-mpv.py", str(frameworks / "libmpv.2.dylib")], check=True)
