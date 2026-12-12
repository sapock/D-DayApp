# CLAUDE.md — 우리 디데이

가족끼리 쓰는 디데이 앱. Flutter 코드 하나로 **갤럭시용 APK**(알림·위젯 포함)와 **아이폰용 웹앱(PWA, GitHub Pages)**을 함께 만든다.
사용자와의 대화·문서·커밋 메시지는 **한국어**로 쓴다. 화면 문구는 존댓말의 부드러운 해요체("~해요")로 통일되어 있다.

## 현재 상태 (2026-12-11 기준)

| 항목 | 상태 |
|---|---|
| 웹앱 | https://sapock.github.io/D-DayApp/ 배포됨 (음력, 구글 백업 포함) |
| APK | `v1.0.2` → Releases에 `dday-1.0.2.apk` 업로드됨 (arm64 전용) |
| GitHub Pages | 켜짐 (Source: GitHub Actions) |
| 서명 키 Secrets | 등록됨 (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`=`dday`, `ANDROID_KEY_PASSWORD`). 키 파일 `dday-release.jks`는 사용자가 따로 보관하며 저장소에 없다 |
| Google OAuth | 설정 완료. 웹 클라이언트 ID는 저장소 **Variables**의 `GOOGLE_WEB_CLIENT_ID`. Android 클라이언트(패키지 `com.ourfamily.dday` + 릴리스 키 SHA-1) 등록됨. 동의 화면은 "테스트" 상태, 가족 계정은 테스트 사용자로 등록 |

### 아직 확인 안 된 것 (다음 작업 후보)
- 갤럭시 실기기에서 APK 설치, 알림 수신, 홈 화면 위젯 동작
- 실제 구글 계정으로 드라이브 연결·백업·복원 (웹, 안드로이드 각각)
- 안드로이드 빌드는 로컬에서 한 번도 돌려 보지 않았다. CI(`flutter build apk`)가 유일한 검증 수단이다

## 기능 요약
- 디데이 표시: 미래 `D-12`, 당일 `D-DAY`, 과거 `D+30`, "시작한 날을 1일로 세기"면 `100일째`
- 매년 반복 (양력: 2/29는 평년에 2/28 / 음력: 같은 음력 월·일, 윤달은 평달로, 작은달이면 29일)
- 매년 반복인데 올해 날짜가 이미 지나 다음 날짜가 내년이면, 카드에 "올해는 2026.02.18 (수)에 지났어요"를 한 줄 더 보여 준다 (`thisYearDate`, 음력은 앞뒤 음력 해까지 확인)
- 양력/음력 날짜 지정 (음력은 `klc` 패키지, 한국천문연구원 데이터, **1391~2050년**)
- 가족에게 보내기/가져오기: 메시지 속 `#import=v1.<base64url JSON>` 코드. 웹은 링크를 열면 바로, 앱은 [가져오기]에 붙여넣기
- 구글 드라이브 백업: `drive.appdata` 범위, 앱 전용 숨김 폴더의 `dday_backup.json` 하나. 자동 백업 옵션
- 백업 불러오기: **합치기**(지금 목록에 없는 것만 더함, 같은 id 또는 제목+날짜가 같으면 중복 — `DDayStore.newItemsFrom`, 가져오기 화면과 같은 기준) 또는 **바꾸기**. 연결 전에도 [백업 불러오기]가 보이고, 처음 연결할 때 드라이브에 새 디데이가 있으면 불러올지 물어본다. 웹은 토큰을 조용히 다시 못 받을 수 있어 `connectAndFindBackup()`이 토큰 하나로 연결과 백업 찾기를 함께 한다
- 안드로이드 전용: 예약 알림(당일·1·3·7·30일 전, 시간 설정), 홈 화면 위젯(디데이 하나)
- 데이터는 기기 로컬(`shared_preferences`, 웹은 localStorage)에만 저장. 서버 없음

## 파일 구조

```
lib/
  main.dart                     앱 시작, #import= 링크 감지
  src/
    config.dart                 --dart-define 값 (WEB_URL, RELEASES_URL, GOOGLE_WEB_CLIENT_ID, APP_VERSION)
    theme.dart                  색(AppColors, 6가지 톤)과 글꼴(Noto Sans KR, google_fonts)
    models/
      dday.dart                 DDay 모델, JSON(저장용 toJson / 공유용 toShareJson 짧은 키)
      dday_calc.dart            날짜 계산: targetDate, statusOf, upcomingTargets, dateLabel, 정렬
      lunar.dart                klc 래퍼 (LunarDate, Lunar.toSolar/fromSolar/yearly/leapMonthOf)
    services/
      services.dart             Services.I 싱글턴 (store, native, drive) 초기화
      dday_store.dart           목록·설정 저장(ChangeNotifier), 변경 리스너, 백업 직렬화
      share_codec.dart          공유 메시지/코드 인코딩·파싱
      drive_backup.dart         google_sign_in 7.x(인가만 사용) + Drive REST 직접 호출
    platform/
      native_features.dart      알림·위젯 인터페이스 (조건부 import)
      native_features_io.dart   안드로이드 구현 (flutter_local_notifications, home_widget)
      native_features_stub.dart 웹 구현 (아무것도 안 함)
      url_cleaner*.dart         웹에서 #import= 처리 후 주소 정리
    ui/
      home_screen.dart          목록 (가장 가까운 디데이는 큰 카드)
      edit_screen.dart          추가/수정 (양력·음력 전환, 알림·위젯 옵션)
      lunar_picker.dart         음력 날짜 선택 시트
      share_sheet.dart          보낼 디데이 고르기 → 공유창/복사
      import_screen.dart        받은 메시지 붙여넣기 → 미리보기 → 추가
      settings_screen.dart      알림 시간, 구글 드라이브, 버전
      dday_card.dart            카드 위젯들
android/app/src/main/
  kotlin/com/ourfamily/dday/DdayWidgetProvider.kt   홈 화면 위젯 (날짜 계산을 직접 함)
  res/layout/dday_widget.xml, res/xml/dday_widget_info.xml
  AndroidManifest.xml           알림 권한·리시버, 위젯 리시버
  build.gradle.kts              key.properties 서명, desugaring, compileSdk ≥ 37
test/
  widget_test.dart              날짜 계산·공유 코드 테스트
  lunar_test.dart               음력 변환·반복 테스트 (설날·추석 실제 날짜로 검증)
.github/workflows/release.yml   CI/CD
SETUP.md                        사람용 최초 설정 안내 (Pages, 서명 키, Google Cloud)
assets/icon/                    앱 아이콘 원본 (flutter_launcher_icons 입력)
```

## 빌드·배포

- Flutter **3.50.3** (stable), Dart 3.14. CI도 같은 버전으로 고정 (`FLUTTER_VERSION`)
- `main` push → 테스트(analyze + test) → 웹 빌드 → Pages 배포
- `v*` 태그 push → 테스트 → APK 빌드(서명) → Releases 업로드. **웹은 배포하지 않는다**
- 새 APK를 내려면 버전 태그를 올린다 (`v1.0.2` …). versionCode는 `github.run_number`
- 로컬 확인: `flutter analyze`, `flutter test`, `flutter build web`

## 꼭 알아야 할 결정과 함정

1. **Material import는 `package:material_ui/material_ui.dart`**. Flutter 3.47부터 `package:flutter/material.dart`가 deprecated이고, google_fonts 9가 material_ui 타입을 써서 섞으면 타입 오류가 난다. `flutter_localizations`도 쓰지 않는다 (`GlobalMaterialLocalizations`는 material_ui에서).
2. **플랫폼 분기는 조건부 import**: `native_features.dart`는 `if (dart.library.io)`, `url_cleaner.dart`는 `if (dart.library.js_interop)`. home_widget 등은 `dart:io`를 쓰므로 웹 코드에서 직접 import하지 않는다.
3. **klc 버그 두 가지를 `lunar.dart`에서 보정**한다: (a) 양력→음력 변환 때 윤달 여부를 내부 지역변수에만 저장해 밖으로 안 알려줌 → 평달로 되돌려 비교해 판단, (b) 없는 윤달을 넣으면 조용히 평달로 바꿈 → 미리 거른다. klc는 전역 변수로 결과를 돌려주므로 반드시 `Lunar` 래퍼로만 쓴다. 데이터는 음력 2050-11-18까지.
4. `korean_lunar_utils` 패키지는 이름과 달리 **중국 음력 표**를 써서 버렸다.
5. **위젯은 Kotlin에서 날짜를 직접 계산**한다 (앱을 안 열어도 자정 지나면 바뀌도록, 1시간마다 갱신). 음력 반복은 Kotlin이 계산할 수 없어서, 앱이 `w_targets`(앞으로 10번의 날짜, 쉼표 구분)를 미리 저장해 넘긴다. Dart `statusOf()`와 Kotlin `status()`의 규칙을 바꿀 때는 **둘 다** 고쳐야 한다. 위젯 데이터 키: `w_title, w_date, w_emoji, w_color, w_repeat, w_fromOne, w_targets, w_lunar`.
6. **GitHub Pages 환경은 main 브랜치만 배포 허용** (기본 보호 규칙). 그래서 태그 실행에서는 웹 job을 건너뛴다.
7. **구글 로그인은 인가(authorization)만** 쓴다: `GoogleSignIn.instance.authorizationClient.authorizeScopes`. 웹은 `clientId`, 안드로이드는 `serverClientId`로 같은 웹 클라이언트 ID를 넘긴다. 이메일은 Drive `about` API로 얻는다. 웹에서는 조용한 토큰 갱신이 안 될 수 있어 자동 백업이 가끔 건너뛰어진다 (의도된 동작).
8. 알림은 `cancelAll()` 후 전부 다시 예약하는 방식 (`inexactAllowWhileIdle`, 정확한 알람 권한 불필요). 반복 디데이는 다음 2번까지 예약. 목록이 바뀔 때·날짜가 바뀐 뒤 앱이 다시 열릴 때 재예약.
9. 공유 JSON 키는 짧게 유지 (`t,d,l,e,c,r,o,m`). 형식을 바꾸면 접두어를 `v2.`로 올리고 `v1.` 파싱은 남겨 둔다. 알림·위젯 설정은 공유하지 않는다.
10. 저장 키 `ddays.v1`, `settings.v1`. 모델에 필드를 추가할 때는 `fromJson`에서 기본값을 꼭 준다 (기존 데이터 호환).
11. 이 저장소를 만든 Windows PC에서는 경로가 너무 길어 `dart run flutter_launcher_icons`가 실패했다. 아이콘을 다시 만들면 `android/app/src/main/res/drawable-*/ic_launcher_foreground.png`까지 **모두** 커밋됐는지 확인한다 (빠지면 `processReleaseResources`에서 APK 빌드 실패).
12. Actions 로그는 로그인 없이 API로 받을 수 없고, 비로그인 API는 시간당 60회 제한이 있다. 빌드 상태를 반복 조회할 때 주의.
13. **APK 크기**: APK는 `--target-platform android-arm64`로 arm64만 빌드한다 (3개 ABI를 모두 넣으면 59MB, arm64만 넣으면 22.8MB). 폰트는 `GoogleFonts.notoSansKrTextTheme()`처럼 **메서드를 직접 부른다**. `GoogleFontsLite.getTextTheme('이름')`은 폰트 이름표 전체가 앱에 들어가 오히려 `libapp.so`가 1.1MB 커졌다 (v1.0.2에서 확인 후 되돌림).

## 디자인 방향
"너무 딱딱하지 않게, 너무 화려하거나 귀엽기만 하지 않게, 칙칙하지도 않게."
따뜻한 오프화이트 배경 `#FAF6F1`, 본문 `#3D3430`, 포인트 코랄 `#E27D60`, 둥근 카드(20~26px), 큰 숫자는 굵게. 디데이별 색은 `AppColors.tones` 6가지(코랄·세이지·스카이·라벤더·머스타드·로즈) 중 선택.
