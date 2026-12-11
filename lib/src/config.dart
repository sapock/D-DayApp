/// 빌드할 때 `--dart-define`으로 넣는 값들. GitHub Actions가 채워 줘요.
class AppConfig {
  /// 웹앱 주소 (끝에 / 포함). 공유 링크에 쓰여요.
  static const webUrl = String.fromEnvironment(
    'WEB_URL',
    defaultValue: 'https://sapock.github.io/D-DayApp/',
  );

  /// 안드로이드 APK를 받을 수 있는 곳.
  static const releasesUrl = String.fromEnvironment(
    'RELEASES_URL',
    defaultValue: 'https://github.com/sapock/D-DayApp/releases/latest',
  );

  /// Google Cloud의 "웹 애플리케이션" OAuth 클라이언트 ID.
  /// 웹앱 로그인과 안드로이드 로그인(serverClientId) 모두에 쓰여요.
  static const googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

  static bool get driveConfigured => googleWebClientId.isNotEmpty;
}
