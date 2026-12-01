#!/usr/bin/env bash
# Remove the per-user installation created by packaging/install.sh.
set -euo pipefail

PREFIX="${PREFIX:-$HOME/.local}"

rm -rf "$PREFIX/bin/trix"
rm -f "$PREFIX/share/applications/trix.desktop"
rm -f "$PREFIX/share/icons/hicolor/scalable/apps/trix.svg"

if command -v update-desktop-database >/dev/null 2>&1; then
	update-desktop-database "$PREFIX/share/applications" || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
	gtk-update-icon-cache -f -t "$PREFIX/share/icons/hicolor" 2>/dev/null || true
fi

echo "✓ تمت إزالة تريكس من $PREFIX"
