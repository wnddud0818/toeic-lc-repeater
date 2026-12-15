# 로컬 iOS 빌드와 버전 규칙

iOS 기본 빌드는 Xcode Cloud의 `LCRepeater` 스킴이다. GitHub Actions는 보조 검증이다. 아래 로컬 빌드는 사용자가 명시적으로 요청한 비상시에만 실행하며 클라우드 실패 시 자동 전환하지 않는다. 이 문서와 스크립트는 GitHub 원격 설정을 수정하거나 릴리스를 자동 게시하지 않는다.

## 버전 올리기

- 각 앱의 앱 버전은 `MAJOR.MINOR.PATCH`, 빌드 번호는 양의 정수다. 앱마다 독립적으로 관리한다. 일반 버그 수정은 PATCH를 올리고, 배포할 때마다 빌드 번호를 올린다. 같은 버전의 수정 빌드라도 이전에 배포한 빌드 번호를 재사용하지 않는다.
- `MARKETING_VERSION`·`CURRENT_PROJECT_VERSION` 또는 앱 `Info.plist`의 `CFBundleShortVersionString`·`CFBundleVersion`을 저장소에서 관리한다. XcodeGen 저장소는 `project.yml`을 먼저 수정하고 프로젝트를 다시 생성한다. 생성기가 있는 앱은 원본과 생성 결과를 일치시킨다. Daily Lift의 워치·위젯은 본 앱과 같은 버전·빌드 번호를 사용한다. GitHub 실행 번호로 앱 버전을 정하지 않는다.
- 이전 릴리스의 **실제 IPA 메타데이터**와 저장소 버전을 확인한 뒤 값을 올린다. 기존 태그는 유지한다. 새 iOS 태그는 `ios-v<버전>-build<빌드>` 형식을 사용하고, 같은 태그가 이미 있으면 새 빌드 번호를 잡는다. macOS·Windows 버전은 별도로 관리한다.

## 빌드 후 확인

```sh
script=scripts/package-local-ios.sh
[ ! -d DailyLift.xcodeproj ] || script=Scripts/package-local-ios.sh
bash "$script" "$HOME/.hermes/cache/scratch/my-ios-build"
```

출력 경로는 아직 없는 디렉터리를 사용한다. Xcode/iPhoneOS SDK 27.1 이상이 필요하다. 북스캔·DocVault는 XcodeGen이 필요하며, DocVault의 경우 먼저 `scripts/build-rhwp.sh release`로 고정 버전의 실제 HWP 엔진을 준비한다. 소스가 미커밋 상태면 QA용으로만 쓰고 게시 전에 커밋된 소스에서 다시 빌드한다.

아카이브에서 iPhoneOS/arm64와 버전·빌드 번호를 읽어 IPA 이름을 만들고 ZIP 무결성과 SHA-256을 확인한다. 출력된 `build-info.txt`는 어떤 커밋과 SDK에서 패키징했는지 기록한다. 별도 승인 후 정확한 커밋에 릴리스 태그를 연결하고 IPA와 `.sha256`을 함께 올린다. 미서명 IPA이므로 설치에는 별도 서명이 필요하다. 이 작업은 시뮬레이터 QA 또는 실기 검증을 대신하지 않는다.
