"""Record exact Homebrew sources/licenses and reject non-relocatable runtime DLLs."""
import ctypes
import json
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
for lib in frameworks.glob("*.dylib"):
    for line in run("otool", "-L", str(lib)).splitlines()[1:]:
        path = line.strip().split(" (", 1)[0]
        if not path.startswith(("@loader_path/", "@rpath/", "/usr/lib/", "/System/Library/")):
            raise ValueError(f"{lib.name}: non-relocatable dependency {path}")
mpv = ctypes.CDLL(str((frameworks / "libmpv.2.dylib").resolve()))
mpv.mpv_client_api_version.restype = ctypes.c_ulong
v = mpv.mpv_client_api_version()
assert v >> 16 == 2 and v & 65535 >= 5, hex(v)
