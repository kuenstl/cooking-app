#!/bin/sh
# Stops publishing when something personal may have come into the repository: the website and the downloads are public.
# 1. Voice recordings   2. pictures and sounds that nobody has allowed yet, for example scanned drawings
# 3. words from the GitHub secret PRIVATE_WORDS (one per line, for example a name). They are never printed.
# After looking at new pictures or sounds yourself, allow them with: tests/check_private.sh --allow
cd "$(dirname "$0")/.." || exit 1
list=tests/public_files.sha256
# Without -z, git puts names with umlauts in quotes and writes the letters as numbers. No check would find them.
names() { git ls-files -zco --exclude-standard | tr '\0' '\n'; }
media() { names | grep -iE '\.(png|jpe?g|webp|gif|bmp|svg|heic|pdf|ogg|mp3|wav|m4a|flac|opus|mp4|mov)$' | LC_ALL=C sort; }
if [ "$1" = "--allow" ]; then
	media | grep -v '^audio/voice/' | tr '\n' '\0' | xargs -0 sha256sum >"$list"
	echo "$(wc -l <"$list") pictures and sounds are allowed."
	exit 0
fi
found=0
# The computer voice is made by tools/make_voices.py, which lists its files. Only exactly those are fine: a recording with
# the same name has another checksum.
voices="$(media | grep '^audio/voice/' | while read -r file; do
	grep -qxF "$(sha256sum "$file" | cut -c 1-64)  $file" tests/generated_voices.sha256 2>/dev/null || echo "$file"
done)"
if [ -n "$voices" ]; then echo "PRIVATE? Voice recordings:"; echo "$voices"; found=1; fi
new="$(media | grep -v '^audio/voice/' | tr '\n' '\0' | xargs -0 sha256sum | LC_ALL=C sort | { LC_ALL=C sort "$list" >"${TMPDIR:-/tmp}/allowed.$$"; LC_ALL=C comm -23 - "${TMPDIR:-/tmp}/allowed.$$"; rm "${TMPDIR:-/tmp}/allowed.$$"; } | cut -c 67-)"
if [ -n "$new" ]; then echo "PRIVATE? New or changed pictures and sounds:"; echo "$new"; found=1; fi
if [ -n "$PRIVATE_WORDS" ]; then
	words="$(mktemp)"
	printf '%s\n' "$PRIVATE_WORDS" | tr -d '\r' | sed 's/^ *//; s/ *$//; /^$/d' >"$words"
	if [ -s "$words" ]; then
		files="$(names | tr '\n' '\0' | xargs -0 grep -ilwF -f "$words" 2>/dev/null)"
		in_names="$(names | grep -iF -f "$words" | sed 's/.*/(a file name contains it)/')"
		if [ -n "$files$in_names" ]; then echo "PRIVATE? A word from PRIVATE_WORDS is in:"; echo "$files$in_names"; found=1; fi
	fi
	rm "$words"
fi
[ "$found" = 0 ] && echo "Nothing private found: no own recordings, no unknown pictures or sounds."
exit "$found"
