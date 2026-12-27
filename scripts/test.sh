#!/usr/bin/env bash
# Run the whole headless test suite.
#
#   bash scripts/test.sh
#
# The --import pass keeps `res://.godot/global_script_class_cache.cfg` up to
# date. Without it a newly added `class_name` is unknown to `--script` runs,
# because that cache is built by the project scan, not by the runner.
set -uo pipefail

GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT" || exit 2

"$GODOT" --headless --path . --import >/dev/null 2>&1

exec "$GODOT" --headless --path . --script res://tests/run_all.gd
