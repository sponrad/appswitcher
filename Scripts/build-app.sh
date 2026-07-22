#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

CONFIGURATION="${1:-release}"
APP_NAME="AppSwitcher"
BUILD_DIR="$ROOT/.build"
APP_DIR="$ROOT/dist/${APP_NAME}.app"
CONTENTS="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS/MacOS"
RESOURCES_DIR="$CONTENTS/Resources"

echo "==> Resolving packages"
swift package resolve

echo "==> Building ($CONFIGURATION)"
if [[ "$CONFIGURATION" == "debug" ]]; then
  swift build
  BIN="$BUILD_DIR/debug/$APP_NAME"
else
  swift build -c release
  BIN="$BUILD_DIR/release/$APP_NAME"
fi

if [[ ! -x "$BIN" ]]; then
  echo "error: built binary not found at $BIN" >&2
  exit 1
fi

echo "==> Assembling $APP_DIR"
rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
cp "$BIN" "$MACOS_DIR/$APP_NAME"
chmod +x "$MACOS_DIR/$APP_NAME"
cp "$ROOT/App/Info.plist" "$CONTENTS/Info.plist"
if [[ -f "$ROOT/App/AppIcon.icns" ]]; then
  cp "$ROOT/App/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
else
  echo "warning: App/AppIcon.icns missing — app will use the default icon" >&2
fi

# PkgInfo is conventional for APPL bundles
echo -n 'APPL????' > "$CONTENTS/PkgInfo"

if [[ "${SKIP_SIGN:-}" == "1" ]]; then
  echo "==> Skipping code signing (SKIP_SIGN=1)"
else
  echo "==> Ad-hoc code signing"
  # Unsigned downloads often show a false “damaged” Gatekeeper error. Ad-hoc
  # signing makes the bundle valid; users may still need to clear quarantine once.
  codesign --force --deep --sign - "$APP_DIR"
  codesign --verify --verbose=1 "$APP_DIR"
fi

echo "==> Built $APP_DIR"
echo "    Run with: open \"$APP_DIR\""
echo "    For launch-at-login, copy to /Applications first."
