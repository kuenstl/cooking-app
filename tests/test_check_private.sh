#!/bin/sh
# Checks tests/check_private.sh in a small repository of its own, with files that must be found.
script="$(cd "$(dirname "$0")" && pwd)/check_private.sh"
work="$(mktemp -d)"; trap 'rm -r "$work"' EXIT
mkdir -p "$work/tests" "$work/art" "$work/audio/voice"
cp "$script" "$work/tests/"
cd "$work" && git init -q . || exit 1
failed=0; count=0
# expect <0 or 1> <what is tested>
expect() {
	count=$((count + 1))
	PRIVATE_WORDS=Geheimwort sh tests/check_private.sh >out.txt 2>&1; code=$?
	if [ "$code" != "$1" ]; then failed=$((failed + 1)); echo "FAILED: $2"; cat out.txt; fi
	rm out.txt
}
# finds <file> <content>
finds() { echo "$2" >"$1"; expect 1 "must be found: $1"; rm "$1"; }

echo picture >art/brot.png; echo picture >"art/grüne Bohne.png"
sh tests/check_private.sh --allow >/dev/null
expect 0 "allowed pictures are fine, also with an umlaut"
for name in oma "Zeichnung für Oma" 'mit "Zeichen"'; do
	finds "art/$name.png" drawing
	finds "audio/voice/$name.ogg" recording
	finds "$name.txt" "Hier steht das Geheimwort drin"
	finds "$name Geheimwort.txt" nothing
done
echo changed >"art/grüne Bohne.png"; expect 1 "a changed picture must be found, also with an umlaut"
echo "check_private: $count checks, $failed failed"
[ "$failed" = 0 ]
