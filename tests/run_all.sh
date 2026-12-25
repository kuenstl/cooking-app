#!/bin/sh
# Runs all checks, several at the same time. Usage: tests/run_all.sh [path to godot] [folder for the logs]
# The export check needs the export templates. Without them it is skipped, or fails if CI is set.
godot="$(command -v "${1:-godot}")" || { echo "Godot not found"; exit 1; }
if [ -n "$2" ]; then mkdir -p "$2"; logs="$(cd "$2" && pwd)"; else logs="$(mktemp -d)"; fi
cd "$(dirname "$0")/.." || exit 1
tests="$PWD/tests"
failed=0

# Godot always ends with 0 after an import, so the messages decide. The very first import complains about
# the font of the theme, because the font is not imported yet. The second one has to be clean.
"$godot" --headless --import >"$logs/import_first.log" 2>&1
"$godot" --headless --import >"$logs/import.log" 2>&1

ids="$(sed -n 's/^id = "\(.*\)"$/\1/p' data/recipes/*.tres)"
{
	for part in units $ids; do echo "run_tests $part"; done
	for part in files voice layout buttons; do echo "more_tests $part"; done
	for id in $ids; do echo "more_tests touch:$id"; echo "more_tests quit:$id"; done
} >"$logs/parts.txt"

# A script error does not end a test and is not counted by it, so the messages are checked as well.
cat >"$logs/one.sh" <<'EOF'
godot="$1"; logs="$2"; scene="$3"; part="$4"
log="$logs/$scene-$(echo "$part" | tr : -).log"
fast=""; [ "$scene" = more_tests ] && fast="--fixed-fps 60"
timeout 300 "$godot" --headless $fast "res://tests/$scene.tscn" -- --part="$part" >"$log" 2>&1
code=$?
grep -q "checks, 0 failed" "$log" || code=1
grep -qE "SCRIPT ERROR|^ERROR" "$log" && code=1
# The play-throughs may not miss a picture or a sound. The other parts ask for missing ones on purpose.
case "$part" in units|voice) ;; *) grep -qE "Bild fehlt|Geräusch fehlt" "$log" && code=1 ;; esac
[ "$code" = 0 ] || touch "$log.failed"
EOF
jobs="$(($(nproc 2>/dev/null || echo 2) * 2))"
xargs -P "$jobs" -L 1 sh "$logs/one.sh" "$godot" "$logs" <"$logs/parts.txt"

sh tests/test_check_private.sh >"$logs/check_private.log" 2>&1 || touch "$logs/check_private.log.failed"

"$godot" --headless --export-pack Android "$logs/game.pck" >"$logs/export.log" 2>&1
if [ -f "$logs/game.pck" ]; then
	(cd "$logs" && "$godot" --headless --main-pack game.pck --script "$tests/check_export.gd") >"$logs/export_check.log" 2>&1 \
		|| touch "$logs/export_check.log.failed"
	rm "$logs/game.pck"
elif [ -n "$CI" ]; then
	touch "$logs/export.log.failed"
else
	echo "Export check skipped: no pack could be exported"
fi
grep -qE "ERROR|Parse Error" "$logs/import.log" && touch "$logs/import.log.failed"

grep -hE "checks, |^export: " "$logs"/*.log
grep -hE "^NOTE: " "$logs"/*.log | sort | uniq -c
for mark in "$logs"/*.failed; do
	[ -e "$mark" ] || continue
	failed=1
	echo "--- FAILED: $(basename "${mark%.log.failed}")"
	grep -E "FAILED|ERROR|fehlt" "${mark%.failed}" | head -20
done
[ "$failed" = 0 ] && echo "All checks passed."
rm -f "$logs/one.sh" "$logs/parts.txt" "$logs"/*.failed
[ -n "$2" ] || rm -r "$logs"
exit "$failed"
