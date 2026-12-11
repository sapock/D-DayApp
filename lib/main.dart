import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'src/services/services.dart';
import 'src/theme.dart';
import 'src/ui/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Services.init();

  // 웹앱이 공유 링크(#import=...)로 열렸는지.
  String? initialImport;
  if (kIsWeb && Uri.base.fragment.contains('import=')) {
    initialImport = Uri.base.toString();
  }

  runApp(DDayApp(initialImport: initialImport));
}

class DDayApp extends StatelessWidget {
  const DDayApp({super.key, this.initialImport});

  final String? initialImport;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '우리 디데이',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: const Locale('ko', 'KR'),
      supportedLocales: const [Locale('ko', 'KR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: HomeScreen(initialImport: initialImport),
    );
  }
}
