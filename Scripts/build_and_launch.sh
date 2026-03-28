#!/bin/zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT_PATH="$ROOT_DIR/GasUp.xcodeproj"
SCHEME="GasUp"
CONFIGURATION="${CONFIGURATION:-Debug}"
DERIVED_DATA_PATH="$ROOT_DIR/.build/DerivedData"
APP_PATH="$DERIVED_DATA_PATH/Build/Products/$CONFIGURATION/GasUp.app"
EXECUTABLE_PATH="$APP_PATH/Contents/MacOS/GasUp"

ACTION="${1:-build}"

case "$ACTION" in
  list)
    xcodebuild -list -project "$PROJECT_PATH"
    ;;
  build)
    xcodebuild \
      -project "$PROJECT_PATH" \
      -scheme "$SCHEME" \
      -configuration "$CONFIGURATION" \
      -derivedDataPath "$DERIVED_DATA_PATH" \
      build
    ;;
  launch|run)
    "$0" build
    "$EXECUTABLE_PATH" >/tmp/gasup.log 2>&1 &
    ;;
  *)
    echo "Usage: $0 [list|build|launch]" >&2
    exit 1
    ;;
esac
