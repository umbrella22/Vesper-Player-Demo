#!/usr/bin/env bash
# Prepare the sandboxed macOS preview's host-provided libmpv, not the SDK bridge.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
runtime="$root/macos/HostRuntime"
if [[ -e "$runtime" ]]; then
  echo "HostRuntime already exists. Move it aside explicitly before replacing it." >&2
  exit 1
fi
if [[ -n "${VESPER_LIBMPV_PATH:-}" ]]; then
  library="$VESPER_LIBMPV_PATH"
else
  library="$(brew --prefix mpv)/lib/libmpv.2.dylib"
fi
[[ -f "$library" ]] || { echo "A compatible shared libmpv is required." >&2; exit 1; }
if ! command -v delocate-path >/dev/null; then
  echo "Install delocate==0.13.0 in a Python virtual environment and activate it first." >&2
  exit 1
fi
mkdir -p "$root/.build"
stage="$(mktemp -d "$root/.build/mpv.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
mkdir "$stage/runtime"
cp -L "$library" "$stage/runtime/libmpv.2.dylib"
chmod u+w "$stage/runtime/libmpv.2.dylib"
delocate-path -d -L . "$stage/runtime"
for dylib in "$stage/runtime"/*.dylib; do
  chmod u+w "$dylib"
  install_name_tool -id "@rpath/${dylib##*/}" "$dylib"
  codesign --force --sign - "$dylib"
done
mv "$stage/runtime" "$runtime"
echo "Ready: macos/HostRuntime ($(uname -m) local preview)."
