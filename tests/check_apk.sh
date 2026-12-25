#!/bin/sh
# Looks into the finished app: no permission, no internet, no advertising, shop or analytics code, the right signature.
# Usage: tests/check_apk.sh app.apk path/to/build-tools [expected SHA-256 of the certificate]
apk="$1"; tools="$2"; expected="$3"; failed=0
bad() { echo "FAILED: $1"; failed=1; }
[ -s "$apk" ] || { echo "FAILED: there is no APK"; exit 1; }
work="$(mktemp -d)"

permissions="$("$tools/aapt2" dump permissions "$apk")" || bad "permissions cannot be read"
echo "$permissions"
echo "$permissions" | grep -q "^package: at.familie.kleinekueche" || bad "wrong package"
echo "$permissions" | grep -q "permission: " && bad "the app asks for a permission"

# Names of all classes, services and receivers.
"$tools/aapt2" dump xmltree --file AndroidManifest.xml "$apk" >"$work/manifest.txt" || bad "manifest cannot be read"
unzip -qo "$apk" 'classes*.dex' -d "$work" || bad "no code in the app"
cat "$work"/classes*.dex | strings -n 6 >"$work/code.txt"
[ "$(grep -c 'org/godotengine' "$work/code.txt")" -gt 10 ] || bad "code could not be read"
unzip -l "$apk" >"$work/files.txt"
for word in com/google/android/gms com/google/firebase com/android/billingclient com/android/vending com/google/ads \
		com/unity3d com/applovin com/facebook com/appsflyer com/adjust com/ironsource com/mixpanel com/amplitude \
		com/flurry com/onesignal io/sentry com/crashlytics com/bugsnag com/chartboost com/vungle com/inmobi com/segment com/amazon; do
	name="$(echo "$word" | tr / .)"
	if grep -q "L$word/" "$work/code.txt" || grep -qF "$name" "$work/manifest.txt" || grep -qF "$word" "$work/files.txt"; then
		bad "advertising, shop or analytics code: $name"
	fi
done
echo "Android libraries inside: $(sed -n 's#^L\(\(androidx\|com\|org\|io\|net\|kotlinx\{0,1\}\)/[a-z0-9_]*\)/.*#\1#p' "$work/code.txt" | sort -u | tr '\n' ' ')"
echo "Native libraries inside: $(sed -n 's#.*\(lib/.*\.so\)$#\1#p' "$work/files.txt" | tr '\n' ' ')"

signature="$("$tools/apksigner" verify --print-certs "$apk" 2>/dev/null)" || bad "signature is not valid"
fingerprint="$(echo "$signature" | sed -n 's/.*certificate SHA-256 digest: //p' | head -1)"
echo "Signed with: $fingerprint"
if [ -n "$expected" ] && [ "$fingerprint" != "$expected" ]; then bad "signed with another key than expected"; fi
rm -r "$work"
[ "$failed" = 0 ] && echo "APK is fine: no permission, no internet, no advertising, shop or analytics code."
exit "$failed"
