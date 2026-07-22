#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

./Scripts/build-app.sh "${1:-release}"

APP_DIR="$ROOT/dist/AppSwitcher.app"
ZIP="$ROOT/dist/AppSwitcher.zip"

rm -f "$ZIP"
ditto -c -k --norsrc --keepParent "$APP_DIR" "$ZIP"

echo "==> Packaged $ZIP"
ls -lh "$ZIP"
