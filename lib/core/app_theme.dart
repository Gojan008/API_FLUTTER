import 'package:material_ui/material_ui.dart';

/// Paleta oficial del SRS — Comercializadora Fresas del Oriente.
class AppTheme {
  static const Color _seed       = Color(0xFFD86B75); // rosa fresa
  static const Color _bgLight    = Color(0xFFFAF6F0); // fondo claro
  static const Color _bgDark     = Color(0xFF12181F); // fondo oscuro
  static const Color _textLight  = Color(0xFF1E293B); // texto modo claro

  static ThemeData light() {
    final base = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: _seed,
        brightness: Brightness.light,
        surface: _bgLight,
      ),
      useMaterial3: true,
    );
    return base.copyWith(
      scaffoldBackgroundColor: _bgLight,
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: _bgLight,
        foregroundColor: _textLight,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: base.cardTheme.copyWith(
        color: Colors.white,
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  static ThemeData dark() {
    final base = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: _seed,
        brightness: Brightness.dark,
        surface: _bgDark,
      ),
      useMaterial3: true,
    );
    return base.copyWith(
      scaffoldBackgroundColor: _bgDark,
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: _bgDark,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: base.cardTheme.copyWith(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
