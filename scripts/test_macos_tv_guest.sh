#!/usr/bin/env bash
# Exercise the real TV route without opening the user's app sandbox or Keychain.
set -euo pipefail
if [[ $# != 1 || ! "$1" =~ ^BV[[:alnum:]]{10}$ ]]; then
  echo "Usage: bash scripts/test_macos_tv_guest.sh <public-BV-number>" >&2
  exit 2
fi
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
config="$(mktemp -d "${TMPDIR:-/tmp}/vesper-tv-guest.XXXXXX")"
trap 'rm -rf "$config"' EXIT
printf '%s\n' 'VESPER_TV_BUNDLE_ID = dev.ikaros.vesper.desktopAcceptance' 'CODE_SIGN_IDENTITY = -' > "$config/Guest.xcconfig"
flutter pub get --enforce-lockfile
XCODE_XCCONFIG_FILE="$config/Guest.xcconfig" flutter test --no-pub -d macos \
  --dart-define="VESPER_SMOKE_BVID=$1" integration_test/desktop_tv_playback_test.dart
