#!/usr/bin/env bash
# Xcode build phase; embed only the prepared runtime, never overwrite SDK frameworks.
set -euo pipefail
runtime="${VESPER_MACOS_RUNTIME_DIR:-$PROJECT_DIR/HostRuntime}"
if [[ ! -f "$runtime/libmpv.2.dylib" ]]; then
  echo "error: Missing libmpv. Run bash scripts/prepare_macos_runtime.sh or provide VESPER_MACOS_RUNTIME_DIR." >&2
  exit 1
fi
dest="$TARGET_BUILD_DIR/$FRAMEWORKS_FOLDER_PATH"
mkdir -p "$dest"
for dylib in "$runtime"/*.dylib; do
  cp -pL "$dylib" "$dest/"
done
