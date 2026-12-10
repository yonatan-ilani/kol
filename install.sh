#!/bin/bash
# Installs or reinstalls Kol:
#   curl -fsSL https://github.com/yonatan-ilani/kol/releases/latest/download/install.sh | bash
# A file fetched with curl is not quarantined, so macOS opens the app without the "cannot be verified" warning.
set -euo pipefail

URL="https://github.com/yonatan-ilani/kol/releases/latest/download/Kol.app.tar.gz"
DEST="/Applications"

[ "$(uname -s)" = "Darwin" ] || { echo "Kol is a macOS app." >&2; exit 1; }
# uname -m says x86_64 when the terminal runs under Rosetta, so ask the hardware.
[ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" = "1" ] || { echo "Kol needs an Apple Silicon Mac." >&2; exit 1; }
[ "$(sw_vers -productVersion | cut -d. -f1)" -ge 14 ] || { echo "Kol needs macOS 14 or later." >&2; exit 1; }

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

echo "Downloading Kol..."
curl -fL --progress-bar "$URL" -o "$tmp/Kol.app.tar.gz"
tar -xzf "$tmp/Kol.app.tar.gz" -C "$tmp"
[ -d "$tmp/Kol.app" ] || { echo "The download has no Kol.app inside." >&2; exit 1; }

if pgrep -xq Kol; then
  echo "Closing the running Kol..."
  osascript -e 'quit app "Kol"' >/dev/null 2>&1 || true
  sleep 1
fi

if [ -w "$DEST" ]; then SUDO=""; else SUDO="sudo"; echo "Your password is needed to write to $DEST."; fi
$SUDO rm -rf "$DEST/Kol.app"
$SUDO mv "$tmp/Kol.app" "$DEST/Kol.app"

echo "Installed: $DEST/Kol.app"
[ -f "$HOME/.config/kol/env" ] || echo "Note: Kol reads its API keys from ~/.config/kol/env. The README lists them."
command -v claude >/dev/null 2>&1 || echo "Note: watchers need Claude Code (the 'claude' command), signed in once."
open "$DEST/Kol.app"
