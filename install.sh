#!/bin/bash
# Install blueutil-a1016 fork and pair-a1016.sh to ~/bin

set -euo pipefail

readonly REPO_URL="https://github.com/jolshin/blueutil-empty.git"
readonly INSTALL_DIR="${HOME}/bin"
readonly BLUEUTIL_BIN="${INSTALL_DIR}/blueutil-a1016"
readonly PAIR_SCRIPT="${INSTALL_DIR}/pair-a1016"
readonly BUILD_DIR="${TMPDIR:-/tmp}/blueutil-empty-build-$$"

cleanup() {
  rm -rf "$BUILD_DIR"
}
trap cleanup EXIT

mkdir -p "$INSTALL_DIR"

echo ">>> Cloning blueutil-empty..."
git clone --depth 1 "$REPO_URL" "$BUILD_DIR"

echo ">>> Building blueutil-a1016..."
make -C "$BUILD_DIR"

echo ">>> Installing to ${INSTALL_DIR}..."
cp "$BUILD_DIR/blueutil" "$BLUEUTIL_BIN"
chmod +x "$BLUEUTIL_BIN"

SCRIPT_SRC="$(cd "$(dirname "$0")" && pwd)/pair-a1016.sh"
cp "$SCRIPT_SRC" "$PAIR_SCRIPT"
chmod +x "$PAIR_SCRIPT"

echo ""
echo "Installed:"
echo "  ${BLUEUTIL_BIN}"
echo "  ${PAIR_SCRIPT}"
echo ""
echo "Ensure ${INSTALL_DIR} is on your PATH, then run:"
echo "  pair-a1016"
