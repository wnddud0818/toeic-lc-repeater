# iPhone Duo 호환성 개발·검증 가이드

2026-12-11 KST · iOS 포트폴리오 공통 가이드, 2판. 1차 Hermes 가이드에 Claude Code Opus 5.5의 Apple 원문·저장소 재조사를 통합했다. Claude Code 실행 집계에는 웹 도구의 보조 모델 사용도 포함되었다. 아래 §8은 1차 내용에 대한 교정과 추가 사항이다. 앱 빌드나 호환성을 인증하는 문서는 아니다.

## 개정판에서 먼저 볼 항목

- 안쪽 화면은 앱이 선언한 지원 방향을 그대로 따르지 않는다. `UIRequiresFullScreen`도 접고 펼칠 때 크기 변경을 막지 못한다. §8의 조건을 기준으로 검증한다.
- Duo 접근성 검증은 Xcode 27.2 Device Hub의 도구 제약 때문에 실기 검증으로 남긴다. 카메라 액세서리는 Xcode 27.1 시뮬레이터의 거짓 양성 가능성을 고려한다.
- App Store Connect 캡처 규격과 실제 패널 픽셀 수는 별도다. 제출 시점과 요구 범위는 현재 스토어 규정을 다시 확인한다.

## 1. 기존 앱 실행, 전체 화면, 전용 기능은 서로 다른 문제

- **iOS 26 SDK 이하 빌드:** 실행은 되지만 펼치면 중앙의 호환 창과 빈 공간, 접으면 상태 막대와 카메라 왼쪽에 앱이 표시된다. **iOS 27.0 SDK 빌드:** 펼쳤을 때 화면 대부분으로 리사이즈되지만 오른쪽 상태 막대 영역을 피한다. **iOS 27.1 이상 SDK로 다시 빌드:** 화면 전체 공간을 활용하며 일부 자세에서 막대가 세로로 배치된다. 이 기본 동작은 별도 Duo 타깃이나 전용 기능 호출이 아니라 빌드 SDK에 따른다.[1][2]
- 빌드 SDK를 올린다고 최소 지원 OS까지 올릴 필요는 없다. 기존 배포 타깃을 유지하고, 27.1 신규 API는 `if #available(iOS 27.1, *)` 또는 `@available`과 대체 UI로 나눈다. 구 SDK 컴파일도 실제 지원한다면 런타임 분기만으로는 새 심볼을 숨길 수 없으므로 별도 컴파일 경계를 두고 양쪽 Xcode에서 확인한다. 장치 모델명이나 숫자 ID로 기능을 켜지 않는다.[1][6]
- `Info.plist`는 새로운 기기 이름 추가보다 실제 빌드 산출물 검사부터: launch screen 선언, `UISupportedInterfaceOrientations`·iPad 변형과 런타임 방향 제약, `UIRequiresFullScreen`, 장면 등록·다중 장면 설정, 카메라/마이크 권한 설명. `UIRequiresFullScreen`이나 방향 고정으로 리사이즈를 피하지 말고 기존 OS 동작까지 비교 후 수정한다. `UIApplicationSupportsMultipleScenes`는 다중 창 기능의 결정이지 기본 Duo 전체 화면을 켜는 스위치가 아니다.[1][2][5]
- Apple 기술 사양상 바깥은 5.4인치, 안쪽은 7.6인치다. 아래 스크린샷 픽셀 수는 레이아웃 기준점(pt)이 아니다.[8][11]

## 2. 화면보다 뷰가 받은 공간을 기준으로 설계

- SwiftUI는 `GeometryReader`나 `onGeometryChange`로 필요한 치수만 관찰하고 `horizontalSizeClass`와 `verticalSizeClass`를 보조 신호로 삼는다. 단일 열에서 두 열로 바꿀지 두 패널의 최소 폭과 글자 크기로 결정한다. UIKit은 `view.bounds` / `window.bounds`, Auto Layout, `layoutSubviews` / `viewDidLayoutSubviews`, 필요한 경우 `viewWillTransition(to:with:)`와 현행 trait 관찰을 사용한다. `UIScreen.main`, `UIDevice.current.orientation`, `interfaceOrientation`, `.phone`/`.pad`, 알려진 해상도 목록을 레이아웃 선택에 쓰지 않는다. 화면 자체가 필요하면 현재 `windowScene.screen`, 스케일은 `displayScale` 환경값 또는 trait을 읽는다. 새 UIKit 창은 `UIWindow(windowScene:)`에 연결한다.[1][2][6]
- 접기·펼치기는 화면 재배치일 수 있으므로 탐색 스택, 선택 ID, 미저장 초안과 undo, 재생 위치, 타이머·캡처 세션을 레이아웃 분기 아래에 두지 않는다. 동일한 상태 모델을 한 열·두 열 뷰가 공유하게 하고, 장면별 탐색 상태와 앱 전체 저장 상태를 분리한다. 접힘과 백그라운드/잠금/오디오 중단은 같은 이벤트로 처리하지 않는다. 다중 창을 제공한다면 서로 다른 창의 열려 있는 문서와 저장 충돌 정책도 검증한다.[2][5][6]
- Safe area는 비대칭이며 자세·회전·Split View·키보드로 바뀐다. 배경만 필요에 따라 edge-to-edge로 깔고 버튼·텍스트·셔터 등의 전경은 안전 영역에 둔다. 가로 중앙이 꼭 안전 영역 중앙은 아니다. 확대/크롭은 현재 영역과 피사체 기준으로 결정하고, 둥근 모서리는 iOS 26의 `ConcentricRectangle` 같은 시스템 기능을 먼저 검토한다.[1][2]
- 입력 중 접거나 폭이 줄어도 포커스·커서·문자 조합·스크롤이 유지되고 완료/취소가 닿아야 한다. 키보드에 붙이는 UI는 SwiftUI 안전 영역 또는 UIKit `keyboardLayoutGuide`부터 확인한다. 접근성 큰 글씨에는 열 축소·스크롤을 허용하고, 이름이 있는 아이콘·VoiceOver 읽기 순서/포커스·터치 목표 영역이 자세 변경 후에도 유지되는지 검사한다. 이 항목은 프로젝트 검증 권고다.[2][6]

## 3. iOS 27.1 API: 기본 컨테이너 → 영역 → 힌지 순서

- **표준 탐색과 세로 막대:** SwiftUI `NavigationStack`, `NavigationSplitView`, `TabView`, `.toolbar`; UIKit `UINavigationController`, `UITabBarController`, `UINavigationItem`. 세로 막대는 닫힌 바깥 화면과 일부 안쪽 장면에서 시스템이 배치하므로 ‘항상 오른쪽’으로 짜지 않는다. `toolbarVerticalEdge` / `traitCollection.verticalBarEdge`로 필요한 사용자 정의 UI만 보정한다. `cancellationAction`과 `topBarPinnedTrailing` / `pinnedTrailingGroup`으로 닫기·완료를 의미에 맞게 두고, `axisBehavior`·`visibilityPriority`와 overflow로 자리를 조절한다. 아이콘+문자 레이블을 제공한다. 시트 위치가 꼭 필요하면 `presentationPlacement(_:)` / `UISheetPresentationController.preferredPlacement`; 세로 막대를 끄는 `toolbarVerticalBehavior(_:)` / `preferredVerticalBarBehavior`는 이유가 있는 화면만 검토한다.[2][3][6]
- **Reserved regions:** SwiftUI `GeometryProxy.reservedRegions(kind:options:layoutDirectionBehavior:)`; UIKit `UIView.reservedRegions(kind:options:)`. `.division`은 접힘선에 의한 영역 분리, `.occlusion`은 카메라 등 가려지는 영역이다. 현재 *뷰 좌표계*의 `frame`과 활성 상태를 읽는다. 기본은 활성 영역만, 필요하면 `.includeInactive`로 읽되 비활성 영역이나 특정 좌표를 곧바로 기기 판별에 쓰지 않는다. 영역 0개, 여러 개, 회전으로 축이 바뀌는 경우를 모두 처리한다. 안쪽 카메라가 켜질 때 새로 가려지는 영역도 검증한다.[4][6]
- **Arrangement:** `ArrangementView` / `UIArrangementViewController`. `.split`은 내용과 조작부 같은 두 패널을 폭·높이와 접힘선에 맞춰 분리, `.overlay`는 평평할 때 겹쳐 두고 활성 division이 생기면 분리하는 데 적합하다. 표준 분할 탐색이 있으면 먼저 그 동작을 확인한다. 분할 내비게이션·리스트·스크롤 안에 무심코 중첩해 패널 접근성을 잃지 않는다. 배치 분리 기준은 해당 뷰의 geometry와 region이다.[4][6]
- **Hinge:** SwiftUI `.onHingeChange { previous, current in … }` / UIKit `UIHingeInteraction`으로 닫힘·부분 열림·완전 열림·연속 각도를 관찰한다. `hinge == nil` 등 관찰할 상태가 없는 경우는 일반 동작으로 돌아간다. 각도는 효과나 의도적인 제스처용이다. 커스텀 레이아웃을 각도 임계값으로 결정하거나 각도 샘플마다 캡처 재설정·저장을 실행하지 않는다.[4][5]
- **장면·외부 화면:** 안쪽 화면 Split View로 폭이 좁아져도 앱은 같은 일을 할 수 있어야 한다. 다중 창을 실제 제공한다면 새 장면 요청 실패, 장면별 복구·정리도 처리한다. 바깥 화면 동시 표시는 일반 레이아웃의 필수 조건이 아니다. 카메라는 `.sceneAccessory` + `CameraCaptureAccessory`의 현재 사용 가능 여부를 확인하고 사용자 토글과 상태를 맞춘다. 잠금·백그라운드·전환 후 민감 객체나 문서가 바깥 화면에 남지 않는지 실기로 확인한다.[5][6]

## 4. 카메라·스캔·미디어

- 전면 카메라 기본값은 `AVCaptureDevice.DiscoverySession`으로 찾는 **가상 전면 카메라**를 우선 검토한다. Duo에서 가까운 전면 카메라로 자동 전환하며 두 물리 카메라의 공통 기능을 제공한다. 안·밖 카메라를 개별 제어할 때만 `.builtInInnerUltraWideCamera` / `.builtInOuterUltraWideCamera`를 사용한다. `.front`는 하드웨어의 구성상 위치이지 현재 사용자를 향한다는 뜻이 아니다. 구체 방향이 필요할 때 `AVCaptureDeviceDirectionCoordinator`로 관련 뷰 기준 방향을 받고 세션 변경은 캡처 전용 직렬 실행 문맥에서 처리한다. 미지원 조합이면 기존 카메라·포맷으로 돌아간다.[6][10]
- `AVCaptureDevice.RotationCoordinator`로 프리뷰와 저장 방향을 각각 처리한다. 좌우 반전은 사용자에게 보이는 프리뷰와 실제 저장 의도를 분리한다. 뷰가 바뀐 뒤에는 preview layer/Vision/이미지 좌표를 다시 매핑하되, 선택 영역과 OCR·크롭 결과는 원본 이미지 좌표에 보관한다. 해상도·fps·렌즈·권한을 실제 지원 여부로 판정한다. 사진 저장·자동 셔터·녹화 중 접힘에 대해 중복·누락·중단·오류 복구를 확인한다.[6][10]
- 오디오와 타이머는 리사이즈로 다시 시작하지 않는다. 재생 중 접힘, 구간 경계에서 접힘, 백그라운드·통화·블루투스 경로 전환을 따로 검증한다. 초기화 횟수와 현재 위치·반복 횟수를 기록하여 중복 콜백 또는 타이머를 잡는다. 이 항목은 프로젝트 검증 권고다.

## 5. 출시 전 검증표

1. **컴파일·패키지:** Xcode 27.1+ / iOS 27.1+ SDK와 기존 최소 OS를 별도로 기록. 실제 배포용 타깃·설정으로 빌드하고 완성된 `Info.plist`, 앱 확장, Launch Screen, 기본 권한 문구를 확인한다. 구 SDK 호환을 약속했다면 별도 컴파일 잡을 둔다.[1][2]
2. **Duo Device Hub:** 바깥→완전 열림→부분 열림→바깥을 순환, 가로/세로에서 반복. 양방향 Split View와 가장 좁은 창에서 상단·하단·가장자리 조작, 세로 막대·overflow, 시트/팝오버/키보드를 확인한다. 편집·저장·권한 요청이 진행 중일 때도 시험한다. 일반 iPhone과 최소 OS, iPad 지원 앱은 iPad, 대체 리사이즈 검증은 iOS Resizable 또는 macOS 27 iPhone Mirroring을 사용한다. 일반 리사이즈 테스트는 Duo 자세 시험을 대체하지 못한다.[1][2][6]
3. **실기:** 카메라 안팎 선택, 프리뷰 반전·회전, 녹화/자동 촬영·센서 기반 기능, 액세서리 표시, 앱 전환기·잠금·재개를 확인한다. `기기/OS/SDK/빌드/방향/자세/창 폭/재현 단계/기대/관찰/캡처`를 남긴다. 미실행은 통과가 아니다.[5][10]
4. **차단 기준:** 내용 잘림·저장/닫기 접근 불가, 데이터·진행 상태 유실, 이중 저장·촬영, 잘못된 가림/크롭/미러링, 민감한 미리보기 노출, 기본 흐름의 크래시가 하나라도 재현되면 ‘Duo 지원 확인’ 표기를 보류한다. 이 항목은 프로젝트 출시 기준 제안이다.
5. **스토어:** 바깥 `1398×2034` / `2034×1398`, 안쪽 `2007×2853` / `2853×2007`. Apple Developer 공지는 2027년 4월부터 Duo 스크린샷을 요구한다고 안내하며, App Store Connect 규격에는 **iOS 27.1 SDK 이상 앱**이라고 명시되어 있다. 실제 제출 시 최신 규격과 필수 슬롯을 재확인한다. 스크린샷 등록 시 제품 페이지 배지 안내가 있으나 등록 자체가 실기 검증을 뜻하지 않는다.[7][8]

## 6. 프로젝트별 확인 항목 — 저장소 읽기 점검, 미실행

- **Blurapp — `Garim/ContentView.swift`, `PhotoCanvas.swift`, `RegionEditor.swift`:** 이미 활성 `.division`에서 `ArrangementView`와 너비 기반 fallback을 사용한다. 접근성 글자가 큰 상태에서 division 분기가 한 열 규칙보다 먼저 적용되는 점을 우선 재현한다. 접기 중 영역 편집의 선택·드래그·좌표·EXIF 회전이 유지되고 내보낸 사진에 가림이 동일하게 적용되는지 비교한다.
- **book-scanner-ios — `ScannerView.swift`, `PageViewer.swift`, `ZoomableImageView.swift`, `project.yml`:** `NavigationSplitView` 및 geometry 기반 보기가 이미 있다. 접힘과 회전 중 프리뷰 사각형·자동 촬영 상태를 검증한다. 흔들림이나 포맷 전환을 페이지 넘김으로 오인해 중복 촬영하지 않아야 한다. 촬영 → 순서·회전 → OCR 검색 가능 PDF까지 실기에서 한 번에 확인한다.
- **daily-lift — Today/Coach/Stats, `Scripts/duo-hinge`, iOS/App Store CI:** 이미 크기 클래스 기반 변형과 Duo 자동화 경로가 있다. 폭 좁은 안쪽 화면·큰 글씨에서 세트 완료가 닿는지, 휴식 타이머/Live Activity/Watch 이벤트가 중복 생성되지 않는지 확인한다. 자동화 힌지 조작은 로컬 런타임에서 재검증하고 Apple Device Hub를 수동 기준으로 삼는다.
- **docvault-ios — `DocVault/App/RootView.swift`, HWP·Office 편집 및 잠금 화면:** 이미 `NavigationSplitView`, 다중 창을 선언한다. 문서/셀/커서/undo/미저장 초안, 키보드 및 시트 유지, 창 간 동일 문서 저장 충돌을 확인한다. 접힘만으로 잠금이 발생한다고 가정하지 말고 실제 백그라운드·앱 전환기·재활성화에서 잠금/가림 규칙을 독립 검증한다. HWP는 스텁뿐 아니라 실제 rhwp 빌드로 검사한다.
- **quiet-shot — `DuoSupport.swift`, `DuoLayout.swift`, `CameraScreen.swift`, Xcode 프로젝트:** 이미 힌지, reserved regions, 방향 코디네이터, 바깥 프리뷰가 있다. `UIRequiresFullScreen = YES`가 Debug/Release 빌드의 실제 출력과 이전 OS에 무엇을 하는지 먼저 확인하고 검증 없이 키를 바꾸지 않는다. 카메라 방향·프리뷰/저장 반전·녹화 중 전환·바깥 프리뷰 가용성을 실기로 검증한다. 시뮬레이터 테스트는 실제 카메라가 통과했다는 증거가 아니다.
- **toeic-lc-repeater — `ios/LCRepeater/LibraryView.swift`, `PlayerView.swift`:** 현재 가로 공간 기준으로 재생/연습 화면이 두 열로 전환된다. 접힘선이 버튼·문장과 겹치는 케이스 및 큰 글씨에서 두 열 유지 여부를 확인한다. 동일 문장·반복 횟수·재생 위치·가림 상태·트림 시트가 유지되고, 전사/번역 작업도 화면 배치 변경 때문에 취소되지 않는지 확인한다.

## 7. 로컬 검증 범위와 재현

- 이 Mac에서 Xcode 27.2, iOS 시뮬레이터 SDK/런타임 27.2, iPhone Duo 디바이스 타입을 확인했다. `simctl create`는 설치된 27.2 런타임과 `Incompatible device`를 반환했다. Apple 안내대로 Device Hub의 Duo 대상 및 호환 런타임을 확인해야 한다. 현재 이 조사에서 앱 빌드, Duo 실행, 실기 테스트, TestFlight 배포는 수행하지 않았다.[1][2]
- Xcode 공식 `xcrun agent skills export` 실행은 성공했고 `app-resizability`가 포함되었다. 차후 저장소별 변경 작업에서 공식 스킬로 크기·장면·safe area 검사 후 수동 확인한다.[1]
- 별도의 iOS 27.1 릴리스 노트 링크는 확인을 시도했으나 본문을 읽지 못했으며, 기술적 근거로 사용하지 않았다.[9] 신규 기능과 사용 이름은 위 Apple 기술 문서·세션, 공개 SDK 헤더와 저장소의 기존 호출을 대조했다.

## 8. Claude Code Opus 5.5 재조사 — 정정·추가

### 빌드·방향·창

- **바깥 화면**은 일반 iPhone처럼 지원 방향을 따른다. **안쪽 화면**은 그 선언을 존중하지 않으므로 세로 전용 앱도 안쪽 가로와 Split View를 시험한다.[2][5]
- `UIRequiresFullScreen`은 iOS 26에서 deprecated다. iOS 27 SDK 이상으로 빌드한 앱에서 `YES`는 리사이즈 차단이 아니라 이산적인 리사이즈 동작에 영향을 준다. `UIRequiresFullScreenIgnoredStartingWithVersion`을 27 이하로 지정한 경우는 별도다. Duo에서는 접고 펼 때 앱에 리사이즈가 전달된다. [Apple TN3192](https://developer.apple.com/documentation/technotes/tn3192-migrating-your-app-from-the-deprecated-uirequiresfullscreen-key).[2]
- 27 SDK 이상 빌드에는 유효한 런치 화면 선언이 필요하다(168247372). 최신 SDK 빌드는 scene 기반 생명주기를 쓰지 않으면 실행에 실패한다(141837548). 기존 §1의 구성 검사 항목에 두 조건을 추가한다. [iOS 27 릴리스 노트](https://developer.apple.com/documentation/ios-ipados-release-notes/ios-ipados-27-release-notes).
- 바깥 화면에서는 새 창을 만들 수 없다. 앱이 새 창 동작을 제공하면 숨김 또는 실패 안내를 검증한다. `UIWindowSceneActivationAction`은 사용할 수 없을 때 자동으로 숨는다. 접기·펼치기가 언제나 장면을 재생성하지 않는다고 가정하지 않는다.[5]
- 27.1/27.2 간 Duo 앱 레이아웃 동작 차이는 조사한 공식 근거에서 확인하지 못했다. 아래의 차이는 도구·시뮬레이터 제약이다. Catalyst를 빌드하는 경우 Xcode 릴리스 노트의 27.1 API 컴파일 제약을 별도로 확인한다. [Xcode 27.1](https://developer.apple.com/documentation/xcode-release-notes/xcode-27_1-release-notes) · [Xcode 27.2](https://developer.apple.com/documentation/xcode-release-notes/xcode-27_2-release-notes).

### 막대·영역·힌지

- 바깥 화면 시트는 기본 세로 막대, 안쪽은 가운데/leading 시트는 가로, trailing 시트는 세로다. Inspector는 가로다. `NavigationSplitView`에서는 detail 열만 세로 배치 대상이다. `toolbarVerticalEdge`는 실제 표시 여부가 아니라 선호 위치를 나타낸다. 텍스트 전용 도구와 커스텀 뷰는 기본적으로 세로 막대로 옮겨지지 않는다. 키보드 액세서리는 키보드에 붙이고, 가장 중요한 동작이 overflow로 사라지지 않는지 검사한다.[3][6] [Duo HIG](https://developer.apple.com/design/human-interface-guidelines/designing-for-iphone-duo).
- SwiftUI reserved region은 뷰의 top-leading 좌표계이며 RTL에서 기본 미러링된다. 물리 좌표와 대조해야 할 때 `.fixed`를 고려한다. 커스텀 `Layout`의 bounds 원점이 0이 아닐 수 있으므로 배치 시 좌표계를 맞춘다. 평평한 자세의 비활성 division은 폭이 0일 수 있다. 바깥 카메라 occlusion은 Live Activity 표시 때 Dynamic Island 쪽으로 확장될 수 있다. 시스템 구성 요소의 자동 접힘 회피가 커스텀 버튼이나 드래그 핸들에도 적용된다고 가정하지 않는다.[4][6] [Duo HIG](https://developer.apple.com/design/human-interface-guidelines/designing-for-iphone-duo).
- 정식 SwiftUI 이름은 `onHingeChange(isEnabled:_:)`. 처음에도 값을 통지하며 비활성화될 때 힌지 없는 컨텍스트를 받을 수 있다. UIKit은 뷰가 관련 계층을 떠날 때 `update.hinge == nil`을 처리한다. 레이아웃은 여전히 geometry와 영역으로 제어한다.[5] [SwiftUI API](https://developer.apple.com/documentation/swiftui/view/onhingechange(isenabled:_:)) · [UIKit API](https://developer.apple.com/documentation/uikit/uihingeinteraction).

### 카메라 및 검증 환경

- 가상 전면 카메라는 공통 기능을 제공한다. 세션 시작 전 `activePrimaryConstituent`가 없을 수 있고, depth가 필요하면 개별 카메라를 확인한다. 카메라 방향으로 후면까지 선택하는 UI라면 방향 코디네이터에 관련 후면 타입도 포함한다. 최초 콜백 전 빈 방향 맵, descriptor 해석 실패, 뷰별 코디네이터 유지, 입력 교체 후 미러링 재적용을 점검한다. 표준 capture connection에서 수동 미러링할 때는 자동 조정을 먼저 끄고, 직접 렌더링하는 프리뷰는 별도로 검증한다. 카메라 교체 시 `RotationCoordinator`도 다시 만든다.[10] [카메라 방향 공식 가이드](https://developer.apple.com/documentation/avkit/choosing-a-camera-by-the-direction-it-faces).
- 캡처 액세서리는 앱이 안쪽 전체 화면에서 전면에 있고 캡처가 실행 중인 조건을 기준으로 검증한다. 접힘·캡처 중지·백그라운드 때 사라져야 한다. Xcode 27.1 Duo 시뮬레이터는 캡처 세션 없이 두 화면이 표시되는 알려진 문제(190155353)가 있어, 그 환경에서 표시 여부만으로 통과 처리하지 않는다. 실제 영상·카메라 경로는 실기에서 검증한다.[5] [액세서리 문서](https://developer.apple.com/documentation/avfoundation/registering-a-camera-capture-accessory-on-iphone-duo) · [Xcode 27.2 릴리스 노트](https://developer.apple.com/documentation/xcode-release-notes/xcode-27_2-release-notes).
- Device Hub의 Closed/Partially Open/Open 버튼으로 자세를 순환하고, Option을 누른 채 드래그해 임의 각도를 시험한다. 안쪽에서 좌·우 Split View와 키보드 표시 중 전환도 검사한다. 27.2에서 StandBy가 지원되며, VoiceOver·Accessibility Inspector의 Duo 화면 콘텐츠 전달 제한(187148389)은 실기 접근성 시험으로 보완한다. 부팅 직후 검은 캡처 문제가 있으면 렌더가 보인 뒤 다시 찍는다. 27.1 Duo 런타임에서 대부분의 확장 실행·디버깅이 제한되므로 확장 검증은 별도 기록한다. [Device Hub](https://developer.apple.com/documentation/xcode/interacting-with-your-app-in-device-hub) · [Xcode 27.1](https://developer.apple.com/documentation/xcode-release-notes/xcode-27_1-release-notes) · [Xcode 27.2](https://developer.apple.com/documentation/xcode-release-notes/xcode-27_2-release-notes).
- 디버그 증거에 OS/SDK, 자세, 폭(pt), safe area, 영역 활성 상태, 작업 횟수를 남긴다. 각도 한 차례 순환만으로 저장·촬영·타이머 초기화 횟수가 증가하면 원인을 확인한다. Duo 전용 런타임의 실제 설치·구동과 프로젝트 테스트는 이 조사에 포함하지 않았다.

### 스토어 자산

- Apple 기기 사양의 안쪽 디스플레이는 **1878×2670 px**로 표시되는 반면, App Store Connect 안쪽 스크린샷 규격은 **2007×2853 px**(또는 역방향)다. 기기 캡처 결과를 업로드 규격과 별도로 확인한다.[8][11] 앱 프리뷰는 **886×1920 / 1920×886**이며 스크린샷과 별도다. [앱 프리뷰 규격](https://developer.apple.com/help/app-store-connect/reference/app-information/app-preview-specifications).
- 2027년 4월 관련 Apple 공지는 ‘제출되는 모든 앱·게임’, 규격 페이지는 ‘iOS 27.1 SDK 이상 앱’으로 표기 범위가 다르다. 현 시점에는 준비하되 적용 범위는 실제 제출 전에 다시 확인한다.[7][8]

### 프로젝트별 추가 재현·합격 기준

- **Blurapp:** 사진을 확대하고 영역 선택 후 `Partially Open ↔ Open`을 3회 반복한다. `ArrangementView`↔스택 분기 전환 전후 확대·이동·선택 유지 여부를 비교한다. 바깥 세로/가로에서 커스텀 헤더의 ‘사진’ 버튼과 큰 글씨·반접힘에서 도구 잘림도 검사한다.
- **book-scanner-ios:** 안쪽 화면 방향 선언에 기대지 않고 가로/세로 모두 시험한다. 고정된 페이지를 보면서 접고 펴기 10회 후 페이지 증가가 없어야 한다. rear 카메라 프리뷰 반전과 Vision 문서 사각형의 불일치 가능성은 실기에서 확인한다. Opus 재조사는 설정을 읽었으며 스캐너 구현은 별도로 확인하지 못했다.
- **daily-lift:** 휴식 타이머를 시작한 채 바깥 화면 가로/세로에서 세트 완료가 Dynamic Island 인접 영역에 가려지지 않는지 확인한다. 27.1 Duo 확장 제한 때문에 CI의 앱 실행 결과만으로 위젯·Live Activity를 통과시키지 않는다. StandBy·Watch·VoiceOver 증거를 별도로 남긴다.
- **docvault-ios:** 바깥에서 ‘새 창’을 요청했을 때 비활성 또는 명확한 안내를 확인한다. 안쪽 Split View에서 창 폭을 줄여 열이 접힐 때 선택·편집 세션 유지, 설정 시트 닫기 접근성, 앱 잠금 뒤 두 창의 가림을 확인한다. 접기와 실제 `scenePhase` 전환은 별도 기록한다.
- **quiet-shot:** 현재 방향 코디네이터 입력이 전면 타입만 포함한다. 후면을 사용자를 향하게 하는 흐름에 필요한 방향 정보를 어디서 얻는지 확인한다. 문자가 인쇄된 물체로 바깥 프리뷰와 저장 파일의 반전 여부를 비교한다. 안쪽 Split View에서 외부 프리뷰를 켤 수 없는 경우 버튼 상태가 실제 가용성과 맞아야 한다.
- **toeic-lc-repeater:** 영어 공개 상태에서 `720pt` 레이아웃 경계를 접고 펴기로 10회 넘긴다. `SentenceCard`의 상태가 구조 분기에 의해 초기화되지 않아야 한다. 트림 시트를 연 상태에서 범위 값과 저장 대상 문장 유지, 닫힌 화면에서 완료 버튼, 반접힘 가로에서 재생 버튼과 division이 겹치지 않는지 확인한다.

## Sources

[1] https://developer.apple.com/iphone-duo/prepare
[2] https://developer.apple.com/videos/play/tech-talks/111461
[3] https://developer.apple.com/videos/play/tech-talks/111462
[4] https://developer.apple.com/videos/play/tech-talks/111463
[5] https://developer.apple.com/videos/play/tech-talks/111464
[6] https://developer.apple.com/documentation/technologyoverviews/preparing-your-app-for-iphone-duo
[7] https://developer.apple.com/news/?id=kkphp5qo
[8] https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications
[9] https://developer.apple.com/documentation/ios-ipados-release-notes/ios-ipados-27_1-release-notes
[10] https://developer.apple.com/videos/play/tech-talks/111465
[11] https://www.apple.com/iphone-duo/specs
