# 처음 한 번만 하는 설정

순서대로 하면 30분 정도 걸려요. 1~3을 하면 웹앱과 APK 배포가 되고, 4는 구글 드라이브 백업을 쓸 때만 필요해요.

---

## 1. GitHub Pages 켜기 (웹앱)

1. https://github.com/sapock/D-DayApp/settings/pages 로 가요.
2. **Build and deployment → Source**를 **GitHub Actions**로 바꿔요.

이제 `main` 브랜치에 push할 때마다 웹앱이 https://sapock.github.io/D-DayApp/ 에 배포돼요.

> 저장소가 비공개(private)면 무료 요금제에서는 Pages를 쓸 수 없어요. 공개 저장소로 두세요.
> 코드에 비밀번호나 개인 정보는 들어 있지 않아요.

---

## 2. 서명 키 만들기 (안드로이드 APK)

APK는 항상 **같은 키**로 서명해야 가족 휴대폰에서 덮어 설치(업데이트)할 수 있어요.
키는 한 번만 만들고, **파일과 비밀번호를 안전한 곳에 꼭 보관**하세요. 잃어버리면 앱을 지우고 다시 설치해야 해요.

PowerShell에서 (저장소 폴더 **밖**, 예를 들어 문서 폴더에서) 실행해요:

```powershell
keytool -genkeypair -v -storetype PKCS12 -keystore dday-release.jks -alias dday -keyalg RSA -keysize 2048 -validity 10000
```

비밀번호와 이름 등을 물어보면 입력해요 (이름은 아무거나 괜찮아요).
그다음, GitHub에 넣을 수 있게 파일을 글자로 바꿔 클립보드에 복사해요:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$PWD\dday-release.jks")) | Set-Clipboard
```

https://github.com/sapock/D-DayApp/settings/secrets/actions 에서 **New repository secret**으로 아래 4개를 추가해요.

| 이름 | 값 |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | 방금 복사한 긴 글자 (붙여넣기) |
| `ANDROID_KEYSTORE_PASSWORD` | 키를 만들 때 입력한 비밀번호 |
| `ANDROID_KEY_ALIAS` | `dday` |
| `ANDROID_KEY_PASSWORD` | 키 비밀번호 (따로 안 정했으면 위와 같은 비밀번호) |

---

## 3. 첫 배포

코드를 push한 뒤, 버전 태그를 붙여 push하면 APK가 만들어져요:

```powershell
git tag v1.0.0
```

```powershell
git push origin v1.0.0
```

https://github.com/sapock/D-DayApp/actions 에서 진행 상황을 볼 수 있어요.
끝나면 https://github.com/sapock/D-DayApp/releases 에 `dday-1.0.0.apk`가 올라와요.

다음에 고친 버전을 내보낼 때는 `v1.0.1`, `v1.1.0`처럼 숫자를 올려서 태그를 붙이면 돼요.

---

## 4. 구글 드라이브 백업 설정 (선택)

이 설정을 하기 전에는 앱의 설정 화면에 "아직 백업 설정이 안 되어 있어요"라고 나와요. 나머지 기능은 모두 쓸 수 있어요.

### 4-1. 프로젝트와 Drive API

1. https://console.cloud.google.com/ 에서 새 프로젝트를 만들어요 (이름 예: `우리 디데이`).
2. **API 및 서비스 → 라이브러리**에서 **Google Drive API**를 찾아 **사용**을 눌러요.

### 4-2. 동의 화면 (Google 인증 플랫폼)

1. **Google 인증 플랫폼 → 브랜딩**: 앱 이름 `우리 디데이`, 지원 이메일을 입력해요.
2. **대상**: 사용자 유형 **외부**, 게시 상태는 **테스트**로 둬요.
3. **테스트 사용자**에 가족들의 구글 계정(Gmail 주소)을 모두 추가해요. 최대 100명까지 돼요.
   여기 없는 계정은 로그인할 수 없어요.
4. **데이터 액세스 → 범위 추가**에서 `.../auth/drive.appdata`를 추가해요.

> `drive.appdata` 권한으로는 드라이브의 숨겨진 앱 전용 공간만 쓸 수 있어요. 가족들의 다른 드라이브 파일은 볼 수도, 바꿀 수도 없어요.
> 테스트 상태라서 로그인할 때 "Google에서 확인하지 않은 앱" 경고가 나와요. **고급 → 우리 디데이(으)로 이동**을 누르면 돼요.

### 4-3. 클라이언트 2개 만들기

**Google 인증 플랫폼 → 클라이언트 → 클라이언트 만들기**에서:

**① 웹 애플리케이션**
- 승인된 JavaScript 원본: `https://sapock.github.io`
- 만든 뒤 나오는 **클라이언트 ID**(`....apps.googleusercontent.com`)를 복사해 둬요.

**② Android**
- 패키지 이름: `com.ourfamily.dday`
- SHA-1 인증서 지문: 2번에서 만든 키로 확인해요.

  ```powershell
  keytool -list -v -keystore dday-release.jks -alias dday
  ```

  출력에서 `SHA1:` 뒤의 값을 붙여넣어요.

### 4-4. GitHub에 클라이언트 ID 넣기

https://github.com/sapock/D-DayApp/settings/variables/actions 에서 **New repository variable**:

| 이름 | 값 |
|---|---|
| `GOOGLE_WEB_CLIENT_ID` | ①에서 복사한 웹 클라이언트 ID |

> 클라이언트 ID는 비밀번호가 아니라서 Secrets가 아닌 **Variables**에 넣어요.

그다음 `main`에 push하면 웹앱에서, 새 태그(예: `v1.0.1`)를 push하면 APK에서 백업 기능이 켜져요.

---

## 가족에게 알려줄 설치 방법

**갤럭시 (APK)**
1. https://github.com/sapock/D-DayApp/releases/latest 에서 `dday-x.x.x.apk`를 내려받아요.
2. 파일을 열고, "출처를 알 수 없는 앱 설치"를 허용해요.
3. 처음 디데이를 저장할 때 알림 허용을 물어보면 **허용**을 눌러요.
4. 위젯: 홈 화면을 길게 누르고 → 위젯 → "우리 디데이"를 끌어다 놓아요.

**아이폰 (웹앱)**
1. **Safari**로 https://sapock.github.io/D-DayApp/ 를 열어요.
2. 아래쪽 공유 버튼 → **홈 화면에 추가**를 눌러요.
3. 이제 홈 화면 아이콘으로 열면 앱처럼 써요. (알림과 위젯은 지원되지 않아요)

---

## 내 PC에서 직접 고쳐 보고 싶을 때

```powershell
flutter test
```

```powershell
flutter run -d chrome
```

안드로이드 APK를 내 PC에서 만들려면 Android Studio(안드로이드 SDK)가 따로 필요해요. 평소에는 GitHub Actions가 만들어 주니 없어도 돼요.
