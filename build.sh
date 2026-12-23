#!/bin/bash
set -euo pipefail
umask 077

stop() { printf 'STOP: %s\n' "$1" >&2; exit 1; }

[ "$#" -eq 2 ] || stop 'Use build.sh build NEW_OUTPUT_DIRECTORY or build.sh verify PATH_TO_IPA.'
mode=$1
destination=$2
inputs=$(cd -- "$(dirname -- "$0")" && pwd -P)
app=Payload/SyntheticTrial.app
work=$(/usr/bin/mktemp -d "${TMPDIR:-/private/tmp}/synthetic-iphone-trial.XXXXXXXX")
trap '/bin/rm -r -- "$work"' EXIT
cd -- "$work"

verify() {
    local ipa=$1 inventory platform load_commands dependencies
    /usr/bin/unzip -tq "$ipa" >/dev/null
    inventory=$(/usr/bin/unzip -Z1 "$ipa" | LC_ALL=C /usr/bin/sort)
    [ "$inventory" = "$(printf '%s\n' "$app/Info.plist" "$app/SyntheticTrial")" ] || stop 'Unexpected IPA contents.'
    /usr/bin/unzip -p "$ipa" "$app/Info.plist" > inspected.plist
    /usr/bin/cmp -s inspected.plist "$inputs/Info.plist" || stop 'App configuration differs from the reviewed plist.'
    /usr/bin/unzip -p "$ipa" "$app/SyntheticTrial" > inspected-binary
    [ "$(/usr/bin/xcrun lipo -archs inspected-binary)" = arm64 ] || stop 'Expected thin arm64.'
    platform=$(/usr/bin/xcrun vtool -show-build inspected-binary)
    printf '%s\n' "$platform" | /usr/bin/grep -E '^[[:space:]]*platform[[:space:]]+IOS[[:space:]]*$' >/dev/null || stop 'Expected iPhoneOS.'
    load_commands=$(/usr/bin/xcrun otool -l inspected-binary)
    printf '%s\n' "$load_commands" | /usr/bin/awk '
        $1 == "cmd" && ( $2 == "LC_CODE_SIGNATURE" || $2 == "LC_RPATH" || $2 == "LC_REEXPORT_DYLIB" ) { unexpected = 1 }
        END { exit unexpected }
    ' || stop 'Unexpected pre-existing signature or loader configuration.'
    dependencies=$(/usr/bin/xcrun otool -L inspected-binary)
    printf 'Linked libraries (synthetic executable):\n%s\n' "$dependencies"
    printf '%s\n' "$dependencies" | /usr/bin/awk '
        NR == 1 { next }
        $1 == "/System/Library/Frameworks/UIKit.framework/UIKit" { uikit = 1; next }
        $1 == "/System/Library/Frameworks/Foundation.framework/Foundation" ||
        $1 == "/System/Library/Frameworks/CoreFoundation.framework/CoreFoundation" ||
        $1 == "/usr/lib/libobjc.A.dylib" || $1 == "/usr/lib/libSystem.B.dylib" { next }
        { unexpected = 1 }
        END { exit (unexpected || !uikit) }
    ' || stop 'Unexpected linked libraries.'
    /usr/bin/shasum -a 256 < "$ipa" | /usr/bin/awk '{print "IPA SHA-256: " $1}'
    printf 'PASS: unsigned arm64 iPhoneOS, reviewed plist and Apple frameworks only.\n'
}

case "$destination" in
    /*) ;;
    *) stop 'Supply an absolute path.' ;;
esac
case "$mode" in
    build)
        [ ! -e "$destination" ] && [ ! -L "$destination" ] || stop 'Output path already exists.'
        sdk=$(/usr/bin/xcrun --sdk iphoneos --show-sdk-path) || stop 'The full Apple iPhoneOS SDK is required.'
        /usr/bin/xcodebuild -version > TOOLCHAIN.txt
        /usr/bin/xcrun --sdk iphoneos --show-sdk-version >> TOOLCHAIN.txt
        /bin/mkdir -p "$app"
        /usr/bin/plutil -lint "$inputs/Info.plist" >/dev/null
        /bin/cp "$inputs/Info.plist" "$app/Info.plist"
        /usr/bin/xcrun --sdk iphoneos clang -target arm64-apple-ios17.0 -isysroot "$sdk" \
            -fobjc-arc -Os -Wall -Wextra -Werror -framework UIKit -framework Foundation \
            -Wl,-no_adhoc_codesign "$inputs/main.m" -o "$app/SyntheticTrial"
        /usr/bin/zip -q -X SyntheticTrial.ipa "$app/Info.plist" "$app/SyntheticTrial"
        verify "$work/SyntheticTrial.ipa"
        /usr/bin/shasum -a 256 SyntheticTrial.ipa > SHA256SUMS
        ( cd "$inputs" && /usr/bin/shasum -a 256 main.m Info.plist build.sh ) > SOURCES.sha256
        /bin/mkdir "$destination"
        /bin/cp SyntheticTrial.ipa SHA256SUMS SOURCES.sha256 TOOLCHAIN.txt "$destination/"
        ;;
    verify) verify "$destination" ;;
    *) stop 'Unknown command.' ;;
esac
