import 'package:material_ui/material_ui.dart';

class AppTheme {
  // Warm Andhra/Telangana craft palette: Terracotta + Deep Indigo + Ivory
  static const Color terracotta = Color(0xFFC84B31);
  static const Color deepIndigo = Color(0xFF1B4965);
  static const Color turmeric = Color(0xFFE09F3E);
  static const Color leafGreen = Color(0xFF2E7D32);
  static const Color warmIvory = Color(0xFFFAF7F2);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: terracotta,
      primary: terracotta,
      secondary: deepIndigo,
      tertiary: turmeric,
      surface: warmIvory,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: warmIvory,
      appBarTheme: const AppBarTheme(
        backgroundColor: warmIvory,
        foregroundColor: deepIndigo,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: deepIndigo.withValues(alpha: 0.08)),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  /// Dedicated Telugu typography with generous height so Gunintalu & Ottulu never clip.
  static TextStyle teluguDisplay(BuildContext context, {double size = 40}) =>
      TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w700,
        height: 1.45,
        color: deepIndigo,
      );

  static TextStyle teluguBody(BuildContext context, {double size = 20}) =>
      TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w600,
        height: 1.5,
        color: const Color(0xFF1E293B),
      );
}
