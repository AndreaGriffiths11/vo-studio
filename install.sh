#!/usr/bin/env bash
# install.sh — download the right DeepFilterNet binary for this machine
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="$SCRIPT_DIR/bin"
mkdir -p "$BIN_DIR"

OS=$(uname -s)
ARCH=$(uname -m)

case "$OS-$ARCH" in
  Darwin-arm64)  ASSET="deep-filter-0.5.6-aarch64-apple-darwin" ;;
  Darwin-x86_64) ASSET="deep-filter-0.5.6-x86_64-apple-darwin" ;;
  Linux-x86_64)  ASSET="deep-filter-0.5.6-x86_64-unknown-linux-musl" ;;
  Linux-aarch64) ASSET="deep-filter-0.5.6-aarch64-unknown-linux-gnu" ;;
  *)
    echo "Unsupported platform: $OS $ARCH"
    echo "Browse releases at https://github.com/Rikorose/DeepFilterNet/releases"
    exit 1
    ;;
esac

URL="https://github.com/Rikorose/DeepFilterNet/releases/download/v0.5.6/$ASSET"
echo "Downloading $ASSET..."
curl -fL "$URL" -o "$BIN_DIR/deep-filter"
chmod +x "$BIN_DIR/deep-filter"

if ! command -v ffmpeg >/dev/null 2>&1; then
  echo
  echo "WARNING: ffmpeg not found on PATH. Install it before running studio-sound.sh:"
  echo "  macOS:   brew install ffmpeg"
  echo "  Debian:  sudo apt install ffmpeg"
fi

echo "Done. DeepFilterNet installed to $BIN_DIR/deep-filter"
echo "Run: ./studio-sound.sh input.wav output.wav"
