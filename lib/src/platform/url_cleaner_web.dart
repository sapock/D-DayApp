import 'package:web/web.dart' as web;

/// 가져오기 링크(`#import=...`)로 열린 뒤, 새로고침해도 다시 묻지 않도록 주소를 정리해요.
void clearUrlFragment() {
  final loc = web.window.location;
  web.window.history.replaceState(null, '', '${loc.pathname}${loc.search}');
}
