"""Collect the app/SDK licenses from the packages actually selected by Pub."""
import json
import shutil
import sys
from pathlib import Path
from urllib.parse import unquote, urljoin, urlparse

out = Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
shutil.copy2("LICENSE", out / "Vesper-LICENSE.txt")
cfg = Path(".dart_tool/package_config.json").resolve()
for pkg in json.loads(cfg.read_text())["packages"]:
    if pkg["name"] not in ("vesper_player", "vesper_player_desktop", "vesper_player_macos"):
        continue
    root = Path(unquote(urlparse(urljoin(cfg.as_uri(), pkg["rootUri"])).path))
    if sys.platform == "win32" and root.as_posix().startswith("/"):
        root = Path(root.as_posix()[1:])
    dst = out / pkg["name"]
    dst.mkdir(exist_ok=True)
    shutil.copy2(root / "LICENSE", dst / "LICENSE")
    if (root / "notices").is_dir():
        shutil.copytree(root / "notices", dst, dirs_exist_ok=True)
