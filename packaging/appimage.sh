#!/usr/bin/env bash
# Build a portable AppImage from the exported Linux binary.
#
# Usage:
#   VERSION=1.0.0 ./packaging/appimage.sh
#
# APPIMAGETOOL may point to `appimagetool` or to the `AppRun` inside an
# extracted appimagetool release (useful when FUSE is unavailable).
set -euo pipefail

cd "$(dirname "$0")/.."

VERSION="${VERSION:-1.0.0}"
BINARY="build/Trix.x86_64"
APPIMAGETOOL="${APPIMAGETOOL:-appimagetool}"
APPDIR="dist/Trix.AppDir"
OUT="dist/Trix-${VERSION}-x86_64.AppImage"

if [[ ! -f "$BINARY" ]]; then
	echo "لم أجد $BINARY — شغّل packaging/export.sh أولاً." >&2
	exit 1
fi

if ! command -v "$APPIMAGETOOL" >/dev/null 2>&1 && [[ ! -x "$APPIMAGETOOL" ]]; then
	echo "لم أجد appimagetool. مرّر مساره هكذا:" >&2
	echo "  APPIMAGETOOL=/path/to/squashfs-root/AppRun ./packaging/appimage.sh" >&2
	exit 1
fi

rm -rf "$APPDIR"
mkdir -p "$APPDIR/usr/bin" \
	"$APPDIR/usr/share/applications" \
	"$APPDIR/usr/share/icons/hicolor/scalable/apps" \
	"$APPDIR/usr/share/icons/hicolor/256x256/apps"

install -m 755 "$BINARY" "$APPDIR/usr/bin/trix"
install -m 644 assets/icon.svg "$APPDIR/trix.svg"
install -m 644 assets/icon.png "$APPDIR/trix.png"
# appimagetool validates .DirIcon strictly; use the raster version.
install -m 644 assets/icon.png "$APPDIR/.DirIcon"

cat > "$APPDIR/trix.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Trix
Name[ar]=تريكس
Comment=Trix card game (offline)
Comment[ar]=لعبة تريكس أوفلاين
Exec=trix
Icon=trix
Terminal=false
Categories=Game;CardGame;
Keywords=trix;cards;تريكس;
EOF
chmod 644 "$APPDIR/trix.desktop"
cp "$APPDIR/trix.desktop" "$APPDIR/usr/share/applications/trix.desktop"
cp assets/icon.svg "$APPDIR/usr/share/icons/hicolor/scalable/apps/trix.svg"
cp assets/icon.png "$APPDIR/usr/share/icons/hicolor/256x256/apps/trix.png"

cat > "$APPDIR/AppRun" <<'EOF'
#!/bin/sh
HERE="$(dirname "$(readlink -f "$0")")"
exec "$HERE/usr/bin/trix" "$@"
EOF
chmod 755 "$APPDIR/AppRun"

mkdir -p dist
rm -f "$OUT"
ARCH=x86_64 NO_STRIP=1 "$APPIMAGETOOL" --no-appstream "$APPDIR" "$OUT"
chmod 755 "$OUT"
rm -rf "$APPDIR"

echo "✓ تم إنشاء: $OUT"
echo "  التشغيل: chmod +x $OUT && ./$OUT"
