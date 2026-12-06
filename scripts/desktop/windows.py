"""Create the portable ZIP with the matching MSYS2 libmpv dependency closure."""
import ctypes
import hashlib
import os
import shutil
import subprocess
import sys
import time
import zipfile
from pathlib import Path

import pefile

ver, arch, output = sys.argv[1:]
out = Path(output).resolve()
out.mkdir(parents=True, exist_ok=True)
root = Path("build/windows") / arch / "runner/Release"
prefix = Path(os.environ["MPV_PREFIX"])
msys = prefix.parent
mpv = prefix / "bin/libmpv-2.dll"
machine = {"x64": 0x8664, "arm64": 0xaa64}[arch]
def pe(path):
    image = pefile.PE(str(path), fast_load=True)
    assert image.FILE_HEADER.Machine == machine, (path, image.FILE_HEADER.Machine)
    image.parse_data_directories(directories=[pefile.DIRECTORY_ENTRY["IMAGE_DIRECTORY_ENTRY_IMPORT"], pefile.DIRECTORY_ENTRY["IMAGE_DIRECTORY_ENTRY_DELAY_IMPORT"]])
    imports = [e.dll.decode().lower() for attr in ("DIRECTORY_ENTRY_IMPORT", "DIRECTORY_ENTRY_DELAY_IMPORT") for e in getattr(image, attr, [])]
    image.close()
    return imports

shutil.copy2("scripts/desktop/windows-prerequisites.txt", root / "README.txt")
exe = root / "vesper_media.exe"
with pefile.PE(str(exe)) as version_info:
    info = version_info.VS_FIXEDFILEINFO[0]
    binary_version = (info.FileVersionMS >> 16, info.FileVersionMS & 65535, info.FileVersionLS >> 16)
    assert binary_version == tuple(map(int, ver.split("."))), binary_version
for f in (exe, root / "flutter_windows.dll", root / "vesper_desktop.dll", mpv):
    pe(f)
subprocess.run([sys.executable, "scripts/desktop/notices.py", str(root / "licenses")], check=True)
pool = {f.name.lower(): f for f in (prefix / "bin").glob("*.dll")}
queue, seen, owners = [mpv], set(), set()
while queue:
    p = queue.pop()
    n = p.name.lower()
    if n in seen:
        continue
    seen.add(n)
    dest = root / p.name
    if dest.exists() and dest.read_bytes() != p.read_bytes():
        raise ValueError(f"Conflicting DLL: {p.name}")
    shutil.copy2(p, dest)
    # Never copy system DLLs from Windows/System32, only MSYS2 package files.
    queue.extend(pool[n] for n in pe(p) if n in pool and n not in seen)
    owners.add(subprocess.check_output([str(msys / "usr/bin/pacman.exe"), "-Qqo", "/" + prefix.name + "/bin/" + p.name], text=True).strip())
lic = root / "licenses/MSYS2"
lic.mkdir(parents=True)
records = []
msystem_prefix = {"x64": "mingw-w64-ucrt-x86_64-", "arm64": "mingw-w64-clang-aarch64-"}[arch]
for pkg in sorted(owners):
    short = pkg.removeprefix(msystem_prefix)
    for src in (prefix / "share/licenses" / short, prefix / "share/licenses" / pkg):
        if src.is_dir():
            shutil.copytree(src, lic / short, dirs_exist_ok=True)
    records.append(subprocess.check_output([str(msys / "usr/bin/pacman.exe"), "-Qi", pkg], text=True, errors="replace"))
(lic / "PACKAGES.txt").write_text("\n".join(records), encoding="utf-8")
(lic / "SOURCES.txt").write_text("Runtime packages and build recipes (PKGBUILD / upstream source archives): https://packages.msys2.org/ and https://github.com/msys2/MINGW-packages . See PACKAGES.txt for exact versions.\n", encoding="utf-8")
# MSYS is not on the end user's PATH. Exercise the shipped closure from the ZIP,
# including lazy libmpv loading and the real native application window.
for p in root.rglob("*.pdb"):
    p.unlink()
archive = out / f"vesper-v{ver}-windows-{arch}.zip"
with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED, compresslevel=5) as z:
    for f in sorted(root.rglob("*")):
        if f.is_file():
            z.write(f, (Path("Vesper") / f.relative_to(root)).as_posix())
testdir = Path(os.environ["RUNNER_TEMP"]) / ("unpacked-" + arch)
with zipfile.ZipFile(archive) as z:
    assert z.testzip() is None
    z.extractall(testdir)
app = testdir / "Vesper"
subprocess.run([sys.executable, "scripts/desktop/verify-mpv.py", str(app / mpv.name)], check=True)
proc = subprocess.Popen([str(app / exe.name)], cwd=app)
try:
    import ctypes.wintypes as wt
    found = []
    @ctypes.WINFUNCTYPE(wt.BOOL, wt.HWND, wt.LPARAM)
    def visit(hwnd, _):
        pid = wt.DWORD()
        ctypes.windll.user32.GetWindowThreadProcessId(hwnd, ctypes.byref(pid))
        if pid.value == proc.pid and ctypes.windll.user32.IsWindowVisible(hwnd):
            found.append(hwnd)
        return True
    for _ in range(100):
        if proc.poll() is not None:
            raise RuntimeError(f"Packaged application exited: {proc.returncode}")
        ctypes.windll.user32.EnumWindows(visit, 0)
        if found:
            break
        time.sleep(.5)
    assert found, "No visible window from packaged executable"
finally:
    if proc.poll() is None:
        proc.terminate()
        proc.wait(timeout=15)
digest = hashlib.sha256(archive.read_bytes()).hexdigest()
(archive.parent / (archive.name + ".sha256")).write_bytes(f"{digest}  {archive.name}\n".encode())
