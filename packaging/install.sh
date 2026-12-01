#!/usr/bin/env bash
# Install the exported binary as a normal desktop application.
set -euo pipefail

cd "$(dirname "$0")/.."

BIN_SRC="${1:-build/Trix.x86_64}"
PREFIX="${PREFIX:-$HOME/.local}"

if [[ ! -f "$BIN_SRC" ]]; then
	echo "لم أجد الملف التنفيذي: $BIN_SRC"
	echo "صدّر اللعبة أولاً: ./packaging/export.sh"
	exit 1
fi

echo "→ التثبيت في $PREFIX"
install -d "$PREFIX/bin/trix"
install -m 755 "$BIN_SRC" "$PREFIX/bin/trix/Trix.x86_64"

install -d "$PREFIX/share/icons/hicolor/scalable/apps"
install -m 644 assets/icon.svg "$PREFIX/share/icons/hicolor/scalable/apps/trix.svg"

install -d "$PREFIX/share/applications"
cat > "$PREFIX/share/applications/trix.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Trix
Name[ar]=تريكس
Comment=Trix card game (offline)
Comment[ar]=لعبة تريكس أوفلاين
Exec=$PREFIX/bin/trix/Trix.x86_64
Icon=trix
Terminal=false
Categories=Game;CardGame;
Keywords=trix;cards;تريكس;
EOF

chmod 644 "$PREFIX/share/applications/trix.desktop"

if command -v update-desktop-database >/dev/null 2>&1; then
	update-desktop-database "$PREFIX/share/applications" || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
	gtk-update-icon-cache -f -t "$PREFIX/share/icons/hicolor" 2>/dev/null || true
fi

echo "✓ تم التثبيت. ابحث عن «تريكس» في قائمة التطبيقات."
echo "  إزالة: rm -rf $PREFIX/bin/trix $PREFIX/share/applications/trix.desktop $PREFIX/share/icons/hicolor/scalable/apps/trix.svg"
