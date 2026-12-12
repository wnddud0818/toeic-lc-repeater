#!/usr/bin/env bash
# Local iPhoneOS archive and unsigned IPA. No GitHub writes.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
[[ $# == 1 ]] || { printf 'Usage: %s <new-output-directory>\n' "$0" >&2; exit 2; }
out=$1
[[ "$out" == /* ]] || out="$root/$out"
[[ ! -e "$out" ]] || { printf 'Choose a new output directory: %s\n' "$out" >&2; exit 2; }
if [[ -d Garim.xcodeproj ]]; then project=Garim.xcodeproj; scheme=Garim
elif [[ -d DailyLift.xcodeproj ]]; then project=DailyLift.xcodeproj; scheme=DailyLift
elif [[ -d QuietShot.xcodeproj ]]; then project=QuietShot.xcodeproj; scheme=QuietShot
elif [[ -d ios/LCRepeater.xcodeproj ]]; then project=ios/LCRepeater.xcodeproj; scheme=LCRepeater
elif [[ -f project.yml ]] && [[ -d BookScanner ]]; then project=BookScanner.xcodeproj; scheme=BookScanner; xcodegen generate
elif [[ -f project.yml ]] && [[ -d DocVault ]]; then
    project=DocVault.xcodeproj; scheme=DocVault
    info=Vendor/RhwpNative.xcframework/BUILD_INFO.txt
    pin=$(grep -E '^RHWP_REV=' scripts/rhwp.env | cut -d= -f2-)
    [[ "$pin" =~ ^[0-9a-f]{40}$ ]]
    grep -Fxq mode=release "$info" && grep -Fxq native_skia=1 "$info" && grep -Fxq "rhwp_rev=$pin" "$info" || {
        printf 'The real, pinned native-Skia engine is required. See the project README; do not package the stub.\n' >&2; exit 3;
    }
    xcodegen generate
else printf 'Unsupported iOS project\n' >&2; exit 2
fi
sdk=$(xcrun --sdk iphoneos --show-sdk-version)
[[ "$sdk" =~ ^([0-9]+)\.([0-9]+) ]] && (( 10#${BASH_REMATCH[1]} > 27 || (10#${BASH_REMATCH[1]} == 27 && 10#${BASH_REMATCH[2]} >= 1) )) || { printf 'iPhoneOS SDK 27.1 or newer is required.\n' >&2; exit 3; }
status=$(git status --porcelain --untracked-files=all)
commit=$(git rev-parse --verify HEAD)
if [[ -n $status ]]; then state=dirty; else state=clean; fi
mkdir -p "$(dirname "$out")"
mkdir "$out"
{
    printf 'commit=%s\nsource=%s\nsdk=%s\n' "$commit" "$state" "$sdk"
    xcodebuild -version
} > "$out/build-info.txt"
xcodebuild archive -project "$project" -scheme "$scheme" -configuration Release \
    -destination 'generic/platform=iOS' -archivePath "$out/$scheme.xcarchive" \
    -derivedDataPath "$out/DerivedData" -jobs 2 \
    CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY= > "$out/archive.log" 2>&1 || {
        printf 'Archive failed; see %s/archive.log\n' "$out" >&2; exit 4;
    }
app="$out/$scheme.xcarchive/Products/Applications/$scheme.app"
info="$app/Info.plist"
val() { plutil -extract "$1" raw "$2"; }
v=$(val CFBundleShortVersionString "$info"); n=$(val CFBundleVersion "$info")
[[ "$v" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ && "$n" =~ ^[1-9][0-9]*$ ]] || { printf 'Invalid archived iOS version/build: %s/%s\n' "$v" "$n" >&2; exit 5; }
[[ $(val CFBundleSupportedPlatforms.0 "$info") == iPhoneOS ]]
xcrun lipo -verify_arch arm64 "$app/$(val CFBundleExecutable "$info")"
if [[ "$scheme" == DailyLift ]]; then
    for p in "$app/Watch/DailyLiftWatch.app/Info.plist" "$app/PlugIns/DailyLiftWidgets.appex/Info.plist"; do
        [[ $(val CFBundleShortVersionString "$p") == "$v" && $(val CFBundleVersion "$p") == "$n" ]]
    done
fi
mkdir "$out/Payload"
cp -R "$app" "$out/Payload/"
asset="$scheme-$v-build$n-unsigned.ipa"
(
    cd "$out"
    zip -qry "$asset" Payload
    unzip -tq "$asset"
    shasum -a 256 "$asset" > "$asset.sha256"
    shasum -a 256 -c "$asset.sha256"
)
printf 'version=%s\nbuild=%s\nasset=%s\nsuggested_tag=ios-v%s-build%s\n' "$v" "$n" "$asset" "$v" "$n" >> "$out/build-info.txt"
printf '%s\n' "$out/$asset"
if [[ "$scheme" == DailyLift ]]; then
    no_watch="$scheme-$v-build$n-unsigned-no-watch.ipa"
    mkdir -p "$out/no-watch/Payload"
    cp -R "$app" "$out/no-watch/Payload/"
    rm -rf "$out/no-watch/Payload/$scheme.app/Watch"
    (cd "$out/no-watch"; zip -qry "../$no_watch" Payload)
    (cd "$out"; unzip -tq "$no_watch"; shasum -a 256 "$no_watch" > "$no_watch.sha256"; shasum -a 256 -c "$no_watch.sha256")
    printf 'asset_no_watch=%s\n' "$no_watch" >> "$out/build-info.txt"
    printf '%s\n' "$out/$no_watch"
fi
if [[ "$state" == dirty ]]; then printf 'Local QA only: the source tree was dirty. Archive again from a clean commit before publishing.\n' >&2; fi
