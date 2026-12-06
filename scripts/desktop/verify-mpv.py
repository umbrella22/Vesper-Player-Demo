"""Play a locally generated clip through the actual packaged libmpv (no network)."""
import ctypes as c
import os
import sys
import tempfile
import time
from pathlib import Path

library = sys.argv[1]
# Keep the packaged DLL directory in scope; MSYS2 isn't on the consumer's PATH.
dll_directory = os.add_dll_directory(str(Path(library).parent)) if os.name == "nt" else None
mpv = c.CDLL(library)
def bind(name, result, *args):
    fn = getattr(mpv, "mpv_" + name)
    fn.restype, fn.argtypes = result, args
    return fn

version = bind("client_api_version", c.c_ulong)()
if not (version >> 16 == 2 and version & 65535 >= 5):
    raise RuntimeError(f"Incompatible libmpv API {version:#x}")
create = bind("create", c.c_void_p)
option = bind("set_option_string", c.c_int, c.c_void_p, c.c_char_p, c.c_char_p)
init = bind("initialize", c.c_int, c.c_void_p)
command = bind("command", c.c_int, c.c_void_p, c.POINTER(c.c_char_p))
get = bind("get_property", c.c_int, c.c_void_p, c.c_char_p, c.c_int, c.c_void_p)
destroy = bind("terminate_destroy", None, c.c_void_p)
with tempfile.TemporaryDirectory() as tmp:
    video = Path(tmp) / "sample.y4m"
    frame = b"FRAME\n" + bytes([96]) * (64 * 48) + bytes([128]) * (64 * 48 // 2)
    video.write_bytes(b"YUV4MPEG2 W64 H48 F25:1 Ip A1:1 C420jpeg\n" + frame * 125)
    handle = create()
    if not handle:
        raise RuntimeError("mpv_create failed")
    try:
        for k, v in [(b"config", b"no"), (b"vo", b"null"), (b"ao", b"null"), (b"hwdec", b"no")]:
            assert option(handle, k, v) >= 0, k
        assert init(handle) >= 0
        assert command(handle, (c.c_char_p * 3)(b"loadfile", os.fsencode(video), None)) >= 0
        end = time.monotonic() + 15
        width, pos = c.c_int64(), c.c_double()
        while time.monotonic() < end:
            if (get(handle, b"video-params/w", 4, c.byref(width)) == 0 and width.value == 64
                    and get(handle, b"time-pos", 5, c.byref(pos)) == 0 and pos.value > 0.15):
                print(f"libmpv {version >> 16}.{version & 65535}: decoded {width.value}px, clock {pos.value:.3f}s")
                break
            time.sleep(.05)
        else:
            raise RuntimeError("No decoded clip with advancing clock")
    finally:
        destroy(handle)
