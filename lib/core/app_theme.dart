import 'package:material_ui/material_ui.dart';

/// Paleta oficial — Comercializadora Fresas del Oriente.
class ForesasColors {
  ForesasColors._();

  static const verdeOscuro = Color(0xFF244D3D);
  static const verdeNatural = Color(0xFF6D9F78);
  static const rosaFresa = Color(0xFFD96876);
  static const fondo = Color(0xFFF6F8F5);
  static const blanco = Color(0xFFFFFFFF);
  static const textoPrincipal = Color(0xFF25342C);
  static const textoSecundario = Color(0xFF77827B);

  // Variantes derivadas
  static const verdeOscuroContainer = Color(0xFFCDE8DC);
  static const rosaFresaContainer = Color(0xFFFFDADD);
  static const fondoOscuro = Color(0xFF111A15);
  static const superficieOscura = Color(0xFF1C2820);
}

class AppTheme {
  AppTheme._();

  // ── Tema claro ─────────────────────────────────────────────
  static ThemeData light() {
    final cs = ColorScheme(
      brightness: Brightness.light,
      // primario = verde oscuro
      primary: ForesasColors.verdeOscuro,
      onPrimary: ForesasColors.blanco,
      primaryContainer: ForesasColors.verdeOscuroContainer,
      onPrimaryContainer: ForesasColors.verdeOscuro,
      // secundario = verde natural
      secondary: ForesasColors.verdeNatural,
      onSecondary: ForesasColors.blanco,
      secondaryContainer: const Color(0xFFD6EDDA),
      onSecondaryContainer: const Color(0xFF1A3D22),
      // terciario = rosa fresa
      tertiary: ForesasColors.rosaFresa,
      onTertiary: ForesasColors.blanco,
      tertiaryContainer: ForesasColors.rosaFresaContainer,
      onTertiaryContainer: const Color(0xFF5C1621),
      // errores
      error: const Color(0xFFBA1A1A),
      onError: ForesasColors.blanco,
      errorContainer: const Color(0xFFFFDAD6),
      onErrorContainer: const Color(0xFF410002),
      // superficies
      surface: ForesasColors.fondo,
      onSurface: ForesasColors.textoPrincipal,
      surfaceContainerLow: ForesasColors.blanco,
      surfaceContainer: const Color(0xFFEDF0EB),
      surfaceContainerHigh: const Color(0xFFE5E9E4),
      onSurfaceVariant: ForesasColors.textoSecundario,
      outline: const Color(0xFFB0BAB3),
      outlineVariant: const Color(0xFFD8DED9),
      scrim: Colors.black,
      inverseSurface: ForesasColors.verdeOscuro,
      onInverseSurface: ForesasColors.fondo,
      inversePrimary: ForesasColors.verdeNatural,
    );

    return _buildTheme(cs);
  }

  // ── Tema oscuro ────────────────────────────────────────────
  static ThemeData dark() {
    final cs = ColorScheme(
      brightness: Brightness.dark,
      primary: ForesasColors.verdeNatural,
      onPrimary: ForesasColors.fondoOscuro,
      primaryContainer: ForesasColors.verdeOscuro,
      onPrimaryContainer: ForesasColors.verdeOscuroContainer,
      secondary: const Color(0xFFAAD0B0),
      onSecondary: const Color(0xFF0F2E18),
      secondaryContainer: const Color(0xFF274D30),
      onSecondaryContainer: const Color(0xFFD6EDDA),
      tertiary: const Color(0xFFFFB1BB),
      onTertiary: const Color(0xFF5C1621),
      tertiaryContainer: const Color(0xFF7D2C38),
      onTertiaryContainer: ForesasColors.rosaFresaContainer,
      error: const Color(0xFFFFB4AB),
      onError: const Color(0xFF690005),
      errorContainer: const Color(0xFF93000A),
      onErrorContainer: const Color(0xFFFFDAD6),
      surface: ForesasColors.fondoOscuro,
      onSurface: const Color(0xFFDDE4DD),
      surfaceContainerLow: ForesasColors.superficieOscura,
      surfaceContainer: const Color(0xFF232E27),
      surfaceContainerHigh: const Color(0xFF2D3A30),
      onSurfaceVariant: const Color(0xFFBBC9BD),
      outline: const Color(0xFF859188),
      outlineVariant: const Color(0xFF3B4A3E),
      scrim: Colors.black,
      inverseSurface: const Color(0xFFDDE4DD),
      onInverseSurface: ForesasColors.fondoOscuro,
      inversePrimary: ForesasColors.verdeOscuro,
    );

    return _buildTheme(cs);
  }

  // ── Constructor compartido ─────────────────────────────────
  static ThemeData _buildTheme(ColorScheme cs) {
    final isDark = cs.brightness == Brightness.dark;

    // Fuente base del sistema (evita dependencia de Google Fonts)
    const textTheme = TextTheme(
      displayLarge: TextStyle(fontWeight: FontWeight.w300, letterSpacing: -1),
      headlineMedium: TextStyle(fontWeight: FontWeight.w600),
      titleLarge: TextStyle(fontWeight: FontWeight.w600, fontSize: 20),
      titleMedium: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
      titleSmall: TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
      bodyMedium: TextStyle(fontSize: 14, height: 1.5),
      bodySmall: TextStyle(fontSize: 12, height: 1.4),
      labelLarge: TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: 14,
        letterSpacing: 0.1,
      ),
    );

    return ThemeData(
      colorScheme: cs,
      useMaterial3: true,
      textTheme: textTheme.apply(
        bodyColor: cs.onSurface,
        displayColor: cs.onSurface,
      ),
      scaffoldBackgroundColor: cs.surface,

      // AppBar
      appBarTheme: AppBarTheme(
        backgroundColor: cs.surface,
        foregroundColor: cs.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 1,
        shadowColor: cs.outlineVariant,
        titleTextStyle: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 18,
          color: cs.onSurface,
          letterSpacing: -0.3,
        ),
      ),

      // Tarjetas
      cardTheme: CardThemeData(
        color: isDark ? cs.surfaceContainerLow : ForesasColors.blanco,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: cs.outlineVariant, width: 1),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
      ),

      // Campos de texto — OutlineInputBorder por defecto para todo el app
      inputDecorationTheme: InputDecorationThemeData(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: cs.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: cs.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: cs.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: cs.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: cs.error, width: 2),
        ),
        // contentPadding uniforme — sin isDense para evitar assert 973
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        floatingLabelBehavior: FloatingLabelBehavior.auto,
        labelStyle: TextStyle(color: cs.onSurfaceVariant),
        hintStyle: TextStyle(color: cs.onSurfaceVariant.withAlpha(160)),
        filled: isDark,
        fillColor: isDark ? cs.surfaceContainerLow : null,
      ),

      // Botones rellenos
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: cs.primary,
          foregroundColor: cs.onPrimary,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),

      // Botones delineados
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: cs.primary,
          side: BorderSide(color: cs.primary),
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),

      // Botones de texto
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: cs.primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),

      // Chips
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        side: BorderSide.none,
      ),

      // Barra inferior de navegación
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? cs.surfaceContainerLow : ForesasColors.blanco,
        indicatorColor: cs.primaryContainer,
        labelTextStyle: WidgetStateTextStyle.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            color: selected ? cs.primary : cs.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? cs.primary : cs.onSurfaceVariant,
            size: 22,
          );
        }),
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        height: 64,
      ),

      // Rail de navegación (escritorio / tablet)
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: isDark ? cs.surfaceContainerLow : ForesasColors.blanco,
        indicatorColor: cs.primaryContainer,
        selectedIconTheme: IconThemeData(color: cs.primary),
        unselectedIconTheme: IconThemeData(color: cs.onSurfaceVariant),
        selectedLabelTextStyle: TextStyle(
          color: cs.primary,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
        unselectedLabelTextStyle: TextStyle(
          color: cs.onSurfaceVariant,
          fontSize: 12,
        ),
      ),

      // Divisores
      dividerTheme: DividerThemeData(
        color: cs.outlineVariant,
        thickness: 1,
        space: 1,
      ),

      // Barra de búsqueda / búsqueda en lista
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        minLeadingWidth: 32,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),

      // Snack bar
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor: cs.inverseSurface,
        contentTextStyle: TextStyle(color: cs.onInverseSurface),
      ),

      // BottomSheet
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? cs.surfaceContainerLow : ForesasColors.blanco,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        showDragHandle: true,
        dragHandleColor: isDark ? cs.outlineVariant : const Color(0xFFD8DED9),
      ),

      // Dialogs
      dialogTheme: DialogThemeData(
        backgroundColor: isDark ? cs.surfaceContainerLow : ForesasColors.blanco,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: cs.onSurface,
        ),
      ),
    );
  }
}
