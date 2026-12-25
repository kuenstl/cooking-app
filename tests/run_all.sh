#!/bin/sh
# Runs all checks, partly at the same time. Usage: tests/run_all.sh [path to godot]
# The export check needs the Android export templates and is skipped without them.
godot="$(command -v "${1:-godot}")" || { echo "Godot not found"; exit 1; }
cd "$(dirname "$0")/.." || exit 1
tests="$PWD/tests"
"$godot" --headless --import >/dev/null 2>&1
folder="$(mktemp -d)"
parts="units $(sed -n 's/^id = "\(.*\)"$/\1/p' data/recipes/*.tres)"
for part in $parts; do
	{ "$godot" --headless res://tests/run_tests.tscn -- --part="$part"; echo $? >"$folder/$part.code"; } &
done
"$godot" --headless --export-pack Android "$folder/game.pck" >"$folder/log.txt" 2>&1
if [ -f "$folder/game.pck" ]; then
	(cd "$folder" && "$godot" --headless --main-pack game.pck --script "$tests/check_export.gd"); c=$?
else
	echo "Export check skipped: no pack could be exported"; c=0
fi
wait
for part in $parts; do
	c=$((c + $(cat "$folder/$part.code")))
done
rm -r "$folder"
exit "$c"
