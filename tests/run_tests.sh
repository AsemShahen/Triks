#!/usr/bin/env bash
# Run the headless engine test suite.
set -euo pipefail

cd "$(dirname "$0")/.."

GODOT="${GODOT:-godot}"
if ! command -v "$GODOT" >/dev/null 2>&1; then
	echo "لم أجد Godot. حدّد المسار هكذا: GODOT=/path/to/godot ./tests/run_tests.sh"
	exit 1
fi

"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --script res://tests/run_tests.gd
"$GODOT" --headless --path . --script res://tests/ui_smoke.gd
"$GODOT" --headless --path . --script res://tests/layout_check.gd
