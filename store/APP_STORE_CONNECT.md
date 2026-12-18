# Repeat Player - 반복듣기앱 | App Store Connect 등록 인계서

**프로젝트 `toeic-lc-repeater` · iOS · 한국어 `ko`**

입력값은 같은 폴더의 [asc.ko.json](asc.ko.json)이 기준이다. 이 문서는 등록 순서와 승인 기준이다. 두 파일은 Apple에 전송할 요청 본문이 아니다. `draft`만 문안 후보이며 `null`은 보류, 기존 값 삭제가 아니다.

## 1. 기존 앱 확인

- App Store Connect → 앱 → **Repeat Player - 반복듣기앱**. 번들 ID `com.wnddud0818.RepeatPlayer`와 SKU `REPEATPLAYER-IOS-001` 모두 일치해야 한다. 이름·기본 언어를 바꾸거나 새 앱을 만들지 않는다.
- 2026-12-18 Apple 읽기 조회: iOS **1.0 / PREPARE_FOR_SUBMISSION**, 앱 단위 베타 현지화 0건. 이는 등록 완료나 외부 심사 승인이 아니다. 버전별 입력란과 빌드별 테스트 문구는 다시 조회한다.
- 로컬 버전 **0.3.4**는 위 1.0과 다르다. 배포할 Xcode Cloud 빌드의 실제 버전·빌드 번호·커밋·지원 기기를 확인하고, 버전 조정 승인을 받기 전 임의 변경·연결하지 않는다. TestFlight만 진행할 때 스토어 1.0을 바꾸지 않는다.

## 2. 외부 TestFlight만 진행할 때

앱 → TestFlight → 테스트 정보에서 아래 항목을 등록한다. 정식 스토어 설명·스크린샷 업로드는 선행 조건이 아니다.

- 베타 앱 설명 (`betaAppLocalization.description`): 영어·일본어 음원을 문장별로 반복하고 원문과 한국어 번역을 확인하는 플레이어입니다. 기존 레슨 가져오기와 지원 기기의 새 레슨 생성을 시험해 주세요.
- 피드백 이메일 제안: `support@wnddud.org` (공개 문의처). 개인정보처리방침: https://apps.wnddud.org/repeatplayer/privacy/
- 선택한 빌드 → 테스트할 내용 (`betaBuildLocalization.whatsNew`): ① 기존 레슨을 가져와 한 문장을 세 번 반복하고 다음 문장으로 이동하세요. ② 카드를 눌러 원문과 번역을 확인하고 재실행 후 위치를 확인하세요. ③ iOS 26 이상 지원 기기는 직접 녹음해 둔 영어 또는 일본어 파일로 레슨을 만들어 구간 경계를 확인하세요.
- 베타 앱 심사 정보 → 메모 (정식 심사 메모에도 사용 가능):

> On a supported iOS 26+ device, choose 기기에서 시작하기, select English or Japanese and import a short spoken audio file from Files. Allow Apple language model downloads if prompted. Select a sentence, set repeats and tap the card to reveal text and translation. On older devices use 컴퓨터에서 불러오기 with a .lrlesson file.

심사 담당자 정보는 아래 5절 참고. 테스트 전용 로그인은 불필요할 것으로 보이나 깨끗한 설치에서 핵심 기능까지 직접 접근되는지 확인한다. 기기 권한·시스템 인증은 앱 계정 로그인이 아니다.

내부 전용(`INTERNAL_ONLY`) 빌드는 외부 그룹에 추가할 수 없다. 외부용 빌드가 없으면 중단하고 Xcode Cloud 외부용 아카이브 승인을 요청한다. 기존 내부 자동 배포와 그룹은 유지한다. 외부 심사 요청이 명시된 경우에만 내부 그룹 존재 확인 → 외부 그룹 선택 → 수출 규정 처리된 대상 빌드 추가 → 테스트 내용 대조 → 자동 알림 해제 확인 → 베타 심사 제출. 초대·공개 링크 활성화는 별도 승인 후 진행한다.

## 3. 정식 App Store 입력안

**앱 정보** → 기본 카테고리 `EDUCATION` / 부제 **영어·일본어 문장별 구간 반복 재생**. 보조 카테고리는 선택 사항.

**앱 개인정보** → [개인정보처리방침](https://apps.wnddud.org/repeatplayer/privacy/) · [로컬 사본](../docs/privacy/index.html). 작성일 공개 URL HTTP 200 및 문의 이메일 확인.

**iOS 버전 → 한국어** 아래 값을 각각 별도 필드에 입력한다.

### 프로모션 텍스트
잘 들리지 않는 문장을 골라 여러 번 듣고, 준비가 되면 원문과 한국어 번역을 차례로 확인하세요.

### 설명
음원에서 연습하고 싶은 문장만 골라 원하는 횟수만큼 반복하세요. 원문을 가리고 귀로 먼저 들은 뒤, 카드를 눌러 원문과 한국어 번역을 확인할 수 있습니다.

• 문장별 반복 재생과 마지막 학습 위치 저장
• 폴더별 레슨 관리와 기존 레슨 파일 가져오기
• 지원 기기에서 영어·일본어 음원을 문장으로 나누고 한국어로 번역

기존 레슨은 iOS 17 이상에서 가져올 수 있습니다. 기기에서 새 레슨을 만들려면 iOS 26 이상 지원 기기가 필요하며, 처음에는 언어 모델 다운로드를 위해 인터넷 연결이 필요할 수 있습니다.

### 키워드
`구간반복,듣기연습,반복청취,일본어,영어듣기,쉐도잉,문장학습`

- 지원 URL: **미확정**. 앱 사용 문의 방법과 실제 연락처가 있는 공개 고객지원 페이지를 검증한 뒤 입력한다. 현재 개인정보 문의 페이지나 이메일 주소를 자동 대입하지 않는다.
- 마케팅 URL·앱 미리보기 영상은 선택 사항. 첫 버전의 새로운 기능은 생략한다. 위 테스트 문구를 정식 업데이트 내역에 복사하지 않는다.
- 저작권 표기 후보: `2026 박중영` (권리자와 최초 공개 연도를 확인한 뒤 입력). 라이선스 계약은 기존 설정 유지.

## 4. 스크린샷과 추가 타깃

저장소 루트 기준, 한국어 iPhone 1320×2868 JPEG. 다음 순서로 사용한다.

1. `store/ko-KR/iphone-6.9/01-LCRepeater.jpg`
2. `store/ko-KR/iphone-6.9/02-LCRepeater.jpg`
3. `store/ko-KR/iphone-6.9/03-LCRepeater.jpg`

iPad 지원: 13형 스크린샷 최소 1장 추가 필요(예: 세로 2064×2752). iPhone 이미지 확대 대체 금지.

`store/AppIcon.svg`는 디자인 원본이다. 표시 아이콘은 선택 빌드에서 검증한다. 업로드 전 최신 화면·문구·사용권·개인정보를 육안 검토하고 기존 이미지와 중복되면 건너뛴다. 업로드 후 처리 상태와 순서까지 확인한다.

## 5. 자동으로 확정하지 말아야 할 항목

**이 앱의 검토 포인트:** 선택 파일·전사·번역은 기기 내 처리. Apple 언어 모델 다운로드와 PC 프로그램 구분. 배포권 있는 짧은 음원과 .lrlesson 심사 자료 준비. 시험 브랜드·공식 제휴·내장 강의 주장 금지.

- 심사 연락처: 성·이름·전화(국가번호 포함)·수신 가능한 이메일. 베타와 정식 심사 각각 기존 유효값을 우선 확인한다. 미입력 시 소유자가 안전한 경로로 제공한다. 연락처·로그인 비밀·API 키는 저장소와 대화에 복사하지 않는다. 필요 시 심사 첨부 자료·재현 경로도 준비한다.
- 개인정보 설문 후보: **데이터 수집 안 함 / 추적 없음**. 로컬 처리와 외부 전송을 구분한다. 선택 빌드의 사용 권한, SDK·분석·서버 전송, 개인정보 매니페스트와 방침을 대조한 뒤 승인받는다. 전송이 있다면 유형·목적·사용자 연결·추적 여부를 다시 판정한다.
- 연령 등급: 채팅·공개 사용자 콘텐츠·광고·제한 없는 웹 접근·폭력·성적 표현·사행성·건강 주제 등을 실제 기능에 맞춰 답한다. 로컬 개인 파일과 공개 공유 기능을 구분한다. 등급 숫자를 미리 정하지 않는다. 콘텐츠 권리, 아동용 여부, 접근성 표시도 증거 없이 일괄 체크하지 않는다.
- 수출 규정: 소스상 `ITSAppUsesNonExemptEncryption=false` 설정을 선택 빌드와 내장 타깃에서 재확인한다. 암호화 미사용이라는 뜻은 아니다. 구현·라이브러리·지역 변경 시 재검토한다.
- 가격 및 사용 가능 여부: 무료/유료, 판매 국가, 계약·세금·금융 및 지역별 사업자 신고 상태 확인. 전체 국가 선택을 기본값으로 가정하지 않는다. 출시 방식은 수동 출시 권장. 승인 없이 가격·지역·출시 설정을 변경하지 않는다.

## 6. 다음 AI에게 줄 지시 예시

> 이 저장소의 `store/APP_STORE_CONNECT.md`와 `store/asc.ko.json`을 읽고 **이 앱만** 등록해. 먼저 Apple의 기존 값과 비교하고 비어 있는 한국어 문안과 검증된 URL만 채워. 서로 다른 기존 값과 미확정 항목은 남겨 두고 알려 줘. 빌드 실행·업로드, 법적 응답 확정, 심사 제출, 초대, 공개, 출시는 하지 마.

실행자는 JSON 전체를 전송하지 말고 대상별 리소스를 조회해 필요한 필드만 생성·수정한다. 기존 버전·언어·그룹을 중복 생성하지 않는다. API 미지원 항목은 App Store Connect 웹에서 처리하거나 남은 경로를 보고한다. 작업 후 동일 앱·버전·언어를 재조회해 **반영 / 기존과 동일 / 보류 / 실패**로 나누고, 원하지 않은 제출이나 배포가 없었는지 확인한다.

근거: [기능 설명](../README.md) · [Apple 테스트 정보](https://developer.apple.com/help/app-store-connect/test-a-beta-version/provide-test-information/) · [외부 테스트](https://developer.apple.com/help/app-store-connect/test-a-beta-version/invite-external-testers/) · [버전 입력 항목](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/) · [화면 규격](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/) · [개인정보 기준](https://developer.apple.com/app-store/app-privacy-details/)