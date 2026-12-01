#!/usr/bin/env bash
# Build a standalone Linux binary of the game.
set -euo pipefail

cd "$(dirname "$0")/.."

GODOT="${GODOT:-godot}"
if ! command -v "$GODOT" >/dev/null 2>&1; then
	echo "لم أجد Godot. حدّد المسار هكذا: GODOT=/path/to/godot ./packaging/export.sh"
	exit 1
fi

mkdir -p build
echo "→ تحديث ذاكرة الاستيراد…"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
echo "→ تصدير نسخة الإصدار…"
"$GODOT" --headless --path . --export-release "Linux" "build/Trix.x86_64"

echo "✓ تم: build/Trix.x86_64"
echo "  للتثبيت في قائمة التطبيقات: ./packaging/install.sh"
