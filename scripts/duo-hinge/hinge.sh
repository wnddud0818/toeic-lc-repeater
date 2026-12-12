#!/bin/bash
# 켜져 있는 아이폰 듀오 시뮬레이터를 접거나 폅니다. (Xcode 27.1 이상)
#
#   scripts/duo-hinge/hinge.sh <시뮬레이터 UDID 또는 booted> open     # 펼치기
#   scripts/duo-hinge/hinge.sh <시뮬레이터 UDID 또는 booted> closed   # 접기
#   scripts/duo-hinge/hinge.sh <시뮬레이터 UDID 또는 booted> 120      # 원하는 각도
set -euo pipefail

device="${1:?시뮬레이터 UDID 또는 booted}"
pose="${2:?open, closed 또는 각도}"
case "$pose" in
  open) angle=180 ;;
  closed) angle=0 ;;
  *) angle="$pose" ;;
esac

here="$(cd "$(dirname "$0")" && pwd)"
build=$(mktemp -d "${TMPDIR:-$(getconf DARWIN_USER_TEMP_DIR)}/lcr-duo-hinge.XXXXXXXX")
helper="$build/hinge"
trap 'rm -f -- "$helper"; rmdir -- "$build"' EXIT

# 시뮬레이터 전용으로 새로 빌드하고 이전 실행 파일은 재사용하지 않습니다.
xcrun --sdk iphonesimulator clang -fobjc-arc -arch arm64 -mios-simulator-version-min=27.1 \
  -framework Foundation "-Wl,-sectcreate,__TEXT,__entitlements,$here/entitlements.plist" \
  "$here/hinge.m" -o "$helper"
codesign -s - -f "$helper"

xcrun simctl spawn "$device" "$helper" "$angle:1"
