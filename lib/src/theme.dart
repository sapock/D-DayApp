import 'package:material_ui/material_ui.dart';
// 전체 google_fonts.dart를 쓰면 모든 폰트 메서드가 앱에 들어가서, 크기가 작은 Lite 방식을 써요.
import 'package:google_fonts/google_fonts_lite.dart';

/// 따뜻하고 차분한 톤. 너무 쨍하지 않게, 그렇다고 칙칙하지도 않게.
class AppColors {
  static const background = Color(0xFFFAF6F1); // 따뜻한 오프화이트
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF3D3430); // 본문 (짙은 갈색빛 회색)
  static const inkSoft = Color(0xFF8A7F78);
  static const line = Color(0xFFEDE6DE);
  static const primary = Color(0xFFE27D60); // 코랄 (아이콘과 같은 색)

  /// 디데이마다 고를 수 있는 색. [진한 색, 연한 바탕색]
  static const tones = <List<Color>>[
    [Color(0xFFE27D60), Color(0xFFFCEDE7)], // 코랄
    [Color(0xFF6E9E86), Color(0xFFE8F2EC)], // 세이지
    [Color(0xFF5E8FB8), Color(0xFFE6EFF7)], // 스카이
    [Color(0xFF9A82C2), Color(0xFFEFEAF7)], // 라벤더
    [Color(0xFFD3A24C), Color(0xFFF9F0DE)], // 머스타드
    [Color(0xFFCF7A93), Color(0xFFF9E8ED)], // 로즈
  ];

  static Color tone(int i) => tones[i % tones.length][0];
  static Color toneBg(int i) => tones[i % tones.length][1];
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    surface: AppColors.background,
    onSurface: AppColors.ink,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  final text = GoogleFontsLite.getTextTheme('Noto Sans KR', base.textTheme).apply(
    bodyColor: AppColors.ink,
    displayColor: AppColors.ink,
  );
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.background,
    textTheme: text,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      foregroundColor: AppColors.ink,
      titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.ink,
      foregroundColor: Colors.white,
      elevation: 2,
      shape: StadiumBorder(),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.ink,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink,
        minimumSize: const Size.fromHeight(48),
        side: const BorderSide(color: AppColors.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      side: const BorderSide(color: AppColors.line),
      shape: const StadiumBorder(),
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.toneBg(0),
      labelStyle: text.bodyMedium,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.primary : null),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1, space: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
