#!/bin/sh
# Runs both test parts at the same time. Usage: tests/run_all.sh [path to godot]
godot="${1:-godot}"
cd "$(dirname "$0")/.." || exit 1
"$godot" --headless --import >/dev/null 2>&1
"$godot" --headless res://tests/run_tests.tscn -- --part=units & units=$!
"$godot" --headless res://tests/run_tests.tscn -- --part=game & game=$!
wait $units; a=$?
wait $game; b=$?
exit $((a + b))
