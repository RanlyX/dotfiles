#!/usr/bin/env bash
# Install the MesloLGS NF fonts (the version recommended by Powerlevel10k).
# Supports Linux and macOS. Installs for the current user only; no sudo needed.
#
# Usage:
#   bash install-meslo.sh           Install (existing files are skipped)
#   bash install-meslo.sh --force   Download again and overwrite

set -euo pipefail

BASE_URL="https://github.com/romkatv/powerlevel10k-media/raw/master"
STYLES=("Regular" "Bold" "Italic" "Bold Italic")
FORCE=0

die() { echo "Error: $*" >&2; exit 1; }

case "${1:-}" in
  "") ;;
  -f|--force) FORCE=1 ;;
  -h|--help) echo "Usage: bash $0 [--force]"; exit 0 ;;
  *) die "unknown option: $1 (try --help)" ;;
esac

case "$(uname -s)" in
  Linux)  FONT_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/fonts/MesloLGS-NF" ;;
  Darwin) FONT_DIR="$HOME/Library/Fonts" ;;
  *)      die "unsupported system: $(uname -s)" ;;
esac

if command -v curl >/dev/null 2>&1; then
  download() { curl -fsSL --retry 3 --connect-timeout 15 -o "$2" "$1"; }
elif command -v wget >/dev/null 2>&1; then
  download() { wget -q --tries=3 --timeout=15 -O "$2" "$1"; }
else
  die "curl or wget is required, e.g. sudo apt install curl"
fi

# TrueType files start with 00 01 00 00; this keeps error pages from being installed as fonts.
is_ttf() {
  [ "$(head -c 4 "$1" | od -An -tx1 | tr -d ' \n')" = "00010000" ]
}

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
mkdir -p "$FONT_DIR"

for style in "${STYLES[@]}"; do
  file="MesloLGS NF ${style}.ttf"
  if [ "$FORCE" -eq 0 ] && [ -s "$FONT_DIR/$file" ]; then
    echo "Skipped (already installed): $file"
    continue
  fi
  echo "Downloading: $file"
  download "$BASE_URL/${file// /%20}" "$TMP_DIR/$file" || die "download failed: $file"
  is_ttf "$TMP_DIR/$file" || die "downloaded file is not a valid font: $file"
  mv -f "$TMP_DIR/$file" "$FONT_DIR/$file"
done

if [ "$(uname -s)" = "Linux" ]; then
  if command -v fc-cache >/dev/null 2>&1; then
    fc-cache -f "$FONT_DIR"
  else
    echo "Note: fc-cache not found. Run: sudo apt install fontconfig && fc-cache -f"
  fi
fi

echo
echo "Done. Fonts are in: $FONT_DIR"
echo "Now set your terminal font to: MesloLGS NF"

if grep -qi microsoft /proc/version 2>/dev/null; then
  echo "Note: you are in WSL. Windows Terminal only uses fonts installed on Windows, so copy the .ttf files there and install them."
elif [ -n "${SSH_CONNECTION:-}" ]; then
  echo "Note: you are connected over SSH. Install the fonts on your local computer; fonts on the remote host do not affect your display."
fi
