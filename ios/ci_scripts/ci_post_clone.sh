#!/bin/bash
set -euo pipefail
[[ "${CI_WORKFLOW:?}" == Default && "${CI_XCODEBUILD_ACTION:-}" != archive ]] || exit 0
cd "${CI_PRIMARY_REPOSITORY_PATH:?}"
asset=ios/LCRepeater/Assets.xcassets/CloudLesson.dataset
mkdir -p "$asset"
python3 tests/make_fixture.py "$asset/contract.lrlesson"
printf '%s\n' '{"data":[{"idiom":"universal","filename":"contract.lrlesson"}],"info":{"version":1,"author":"xcode"}}' > "$asset/Contents.json"
asset=ios/LCRepeater/Assets.xcassets/CloudPickerTone.dataset
mkdir -p "$asset"
cp ios/LCRepeaterTests/Fixtures/tone.mp3 "$asset/tone.mp3"
printf '%s\n' '{"data":[{"idiom":"universal","filename":"tone.mp3"}],"info":{"version":1,"author":"xcode"}}' > "$asset/Contents.json"
