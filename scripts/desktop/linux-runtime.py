"""Bundle ELF dependencies for a native AppImage; preserve distro notices."""
from pathlib import Path
import re
import shutil
import subprocess
import sys

base = Path(sys.argv[1])
dest = base / "runtime"
dest.mkdir()
licenses = base / "licenses" / "system-libraries"
licenses.mkdir(parents=True)
# glibc/NSS and the dispatch/driver boundary must match the host.
system = re.compile(r"^(ld-linux.*|lib(c|m|pthread|dl|rt|util|resolv|anl|nss_.*)\.so\..*|lib(EGL|GL|GLX|GLdispatch|GLESv[12](_CM)?|vulkan|drm|gbm)\.so\..*)$")
def output(*cmd):
    return subprocess.check_output(cmd, text=True, stderr=subprocess.STDOUT)
def copy(name, path):
    if system.fullmatch(name) or (dest / name).exists() or (base / "lib" / name).exists():
        return
    shutil.copy2(path, dest / name)
    real = Path(path).resolve()
    for alias in (str(real), str(real).removeprefix("/usr")):
        r = subprocess.run(["dpkg-query", "-S", alias], capture_output=True, text=True)
        if r.returncode == 0:
            pkg = r.stdout.split(":")[0]
            break
    else:
        raise ValueError(f"No source package for {real}")
    notice = Path("/usr/share/doc") / pkg / "copyright"
    shutil.copy2(notice, licenses / (pkg + ".copyright"))
    with (licenses / "packages.tsv").open("a") as f:
        print(name, output("dpkg-query", "-W", "-f=${binary:Package}\t${Version}\t${source:Package}\t${source:Version}", pkg), sep="\t", file=f)
entries = output("ldconfig", "-p")
mpv = Path(re.search(r"libmpv\.so\.2 .*? => (\S+)", entries)[1])
copy("libmpv.so.2", mpv)
for elf in [base / "vesper_media", mpv, *(base / "lib").glob("*.so*")]:
    lines = output("ldd", str(elf))
    if "not found" in lines:
        raise ValueError(f"Unresolved dependency for {elf}: {lines}")
    for name, path in re.findall(r"^\s*(\S+) => (/\S+)", lines, re.M):
        copy(name, path)
# Include license texts referenced by Debian copyright files and provenance.
shutil.copytree("/usr/share/common-licenses", licenses / "common-licenses")
(licenses / "SOURCES.txt").write_text("For the exact Ubuntu source package and version listed in packages.tsv, use apt source NAME=VERSION or https://launchpad.net/ubuntu/+source/NAME/VERSION.\n")
