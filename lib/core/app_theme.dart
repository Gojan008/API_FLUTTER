import 'package:material_ui/material_ui.dart';

/// Paleta oficial — Comercializadora Fresas del Oriente.
class ForesasColors {
  ForesasColors._();

  static const verdeOscuro = Color(0xFF244D3D);
  static const verdeNatural = Color(0xFF6D9F78);
  static const rosaFresa = Color(0xFFD96876);
  static const fondo = Color(0xFFF6F8F5);
  static const fondoSecundario = Color(0xFFEEF2ED);
  static const blanco = Color(0xFFFFFFFF);
  static const textoPrincipal = Color(0xFF25342C);
  static const textoSecundario = Color(0xFF7B847E);
  static const borde = Color(0xFFE4EAE5);
  static const seleccionActiva = Color(0xFFE4EFE6);
  static const menuLateral = Color(0xFF244D3D);

  static const verdeOscuroContainer = seleccionActiva;
  static const rosaFresaContainer = Color(0xFFFCEDEF);
  static const fondoOscuro = Color(0xFF151E19);
  static const fondoSecundarioOscuro = Color(0xFF1B2720);
  static const superficieOscura = Color(0xFF202D25);
  static const menuLateralOscuro = Color(0xFF101A14);
  static const verdePrincipalOscuro = Color(0xFF8DBB91);
  static const verdeSecundarioOscuro = Color(0xFFA5C5AA);
  static const rosaFresaOscuro = Color(0xFFF08A96);
  static const textoPrincipalOscuro = Color(0xFFF2F5F1);
  static const textoSecundarioOscuro = Color(0xFFA7B3AA);
  static const bordeOscuro = Color(0xFF344239);
  static const seleccionActivaOscuro = Color(0xFF2C4435);

  static Color primaryFor(bool isDark) =>
      isDark ? verdePrincipalOscuro : verdeOscuro;
  static Color secondaryFor(bool isDark) =>
      isDark ? verdeSecundarioOscuro : verdeNatural;
  static Color accentFor(bool isDark) => isDark ? rosaFresaOscuro : rosaFresa;
  static Color textPrimaryFor(bool isDark) =>
      isDark ? textoPrincipalOscuro : textoPrincipal;
  static Color textSecondaryFor(bool isDark) =>
      isDark ? textoSecundarioOscuro : textoSecundario;
  static Color selectionFor(bool isDark) =>
      isDark ? seleccionActivaOscuro : seleccionActiva;
  static Color borderFor(bool isDark) => isDark ? bordeOscuro : borde;
}

class ForesasModuleColors {
  ForesasModuleColors._();

  static const dashboardAccent = ForesasColors.rosaFresa;

  static const produccionPrincipal = Color(0xFF285C43);
  static const produccionSecundario = Color(0xFF79A982);
  static const produccionSuave = Color(0xFFC6DFC5);
  static const produccionFondoApoyo = Color(0xFFE9F3E9);
  static const produccionCompletado = Color(0xFF2E8B57);
  static const produccionEnProceso = Color(0xFFE5A93D);
  static const produccionDetenido = ForesasColors.rosaFresa;
  static const produccionPendiente = Color(0xFF64748B);

  static const ventasPrincipal = Color(0xFFC94F62);
  static const ventasSecundario = Color(0xFFE47C89);
  static const ventasSuave = Color(0xFFF4C3C8);
  static const ventasFondoApoyo = Color(0xFFFCEDEF);
  static const ventasCompletada = Color(0xFF2E8B57);
  static const ventasPendiente = Color(0xFFE5A93D);
  static const ventasCancelada = Color(0xFFD9485F);
  static const ventasPorFacturar = Color(0xFF64748B);

  static Color produccionPrimary(bool isDark) =>
      isDark ? ForesasColors.verdePrincipalOscuro : produccionPrincipal;
  static Color produccionSecondary(bool isDark) =>
      isDark ? ForesasColors.verdeSecundarioOscuro : produccionSecundario;
  static Color produccionSoft(bool isDark) =>
      isDark ? ForesasColors.seleccionActivaOscuro : produccionSuave;
  static Color produccionSupportBackground(bool isDark) =>
      isDark ? ForesasColors.fondoSecundarioOscuro : produccionFondoApoyo;

  static Color ventasPrimary(bool isDark) =>
      isDark ? ForesasColors.rosaFresaOscuro : ventasPrincipal;
  static Color ventasSecondary(bool isDark) =>
      isDark ? const Color(0xFFF4A4AE) : ventasSecundario;
  static Color ventasSoft(bool isDark) =>
      isDark ? const Color(0xFF4A2D34) : ventasSuave;
  static Color ventasSupportBackground(bool isDark) =>
      isDark ? const Color(0xFF35242A) : ventasFondoApoyo;

  static Color completado(bool isDark) =>
      isDark ? const Color(0xFF79C99A) : produccionCompletado;
  static Color enProceso(bool isDark) =>
      isDark ? const Color(0xFFF0C36E) : produccionEnProceso;
  static Color detenido(bool isDark) =>
      isDark ? ForesasColors.rosaFresaOscuro : produccionDetenido;
  static Color pendiente(bool isDark) =>
      isDark ? ForesasColors.textoSecundarioOscuro : produccionPendiente;
  static Color cancelada(bool isDark) =>
      isDark ? ForesasColors.rosaFresaOscuro : ventasCancelada;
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
      primaryContainer: ForesasColors.seleccionActiva,
      onPrimaryContainer: ForesasColors.verdeOscuro,
      // secundario = verde natural
      secondary: ForesasColors.verdeNatural,
      onSecondary: ForesasColors.textoPrincipal,
      secondaryContainer: ForesasColors.fondoSecundario,
      onSecondaryContainer: ForesasColors.textoPrincipal,
      // terciario = rosa fresa
      tertiary: ForesasColors.rosaFresa,
      onTertiary: ForesasColors.blanco,
      tertiaryContainer: ForesasModuleColors.ventasSuave,
      onTertiaryContainer: ForesasColors.textoPrincipal,
      // errores
      error: ForesasColors.rosaFresa,
      onError: ForesasColors.blanco,
      errorContainer: ForesasColors.rosaFresaContainer,
      onErrorContainer: const Color(0xFF672B35),
      // superficies
      surface: ForesasColors.fondo,
      onSurface: ForesasColors.textoPrincipal,
      surfaceContainerLow: ForesasColors.blanco,
      surfaceContainer: ForesasColors.fondoSecundario,
      surfaceContainerHigh: ForesasColors.seleccionActiva,
      onSurfaceVariant: ForesasColors.textoSecundario,
      outline: ForesasColors.borde,
      outlineVariant: ForesasColors.borde,
      scrim: Colors.black,
      inverseSurface: ForesasColors.verdeOscuro,
      onInverseSurface: ForesasColors.blanco,
      inversePrimary: ForesasColors.verdeNatural,
    );

    return _buildTheme(cs);
  }

  // ── Tema oscuro ────────────────────────────────────────────
  static ThemeData dark() {
    final cs = ColorScheme(
      brightness: Brightness.dark,
      primary: ForesasColors.verdePrincipalOscuro,
      onPrimary: ForesasColors.fondoOscuro,
      primaryContainer: ForesasColors.seleccionActivaOscuro,
      onPrimaryContainer: ForesasColors.textoPrincipalOscuro,
      secondary: ForesasColors.verdeSecundarioOscuro,
      onSecondary: ForesasColors.fondoOscuro,
      secondaryContainer: ForesasColors.fondoSecundarioOscuro,
      onSecondaryContainer: ForesasColors.textoPrincipalOscuro,
      tertiary: ForesasColors.rosaFresaOscuro,
      onTertiary: ForesasColors.fondoOscuro,
      tertiaryContainer: const Color(0xFF4A2D34),
      onTertiaryContainer: ForesasColors.textoPrincipalOscuro,
      error: ForesasColors.rosaFresaOscuro,
      onError: ForesasColors.fondoOscuro,
      errorContainer: const Color(0xFF4A2D34),
      onErrorContainer: ForesasColors.textoPrincipalOscuro,
      surface: ForesasColors.fondoOscuro,
      onSurface: ForesasColors.textoPrincipalOscuro,
      surfaceContainerLow: ForesasColors.superficieOscura,
      surfaceContainer: ForesasColors.fondoSecundarioOscuro,
      surfaceContainerHigh: ForesasColors.seleccionActivaOscuro,
      onSurfaceVariant: ForesasColors.textoSecundarioOscuro,
      outline: ForesasColors.bordeOscuro,
      outlineVariant: ForesasColors.bordeOscuro,
      scrim: Colors.black,
      inverseSurface: ForesasColors.textoPrincipalOscuro,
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
        color: cs.surfaceContainerLow,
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
        filled: true,
        fillColor: cs.surfaceContainer,
      ),

      // Botones rellenos
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: cs.primary,
          foregroundColor: cs.onPrimary,
          minimumSize: const Size(0, 48),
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
          minimumSize: const Size(0, 48),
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
        backgroundColor: cs.surfaceContainerLow,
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
        backgroundColor: isDark
            ? ForesasColors.menuLateralOscuro
            : ForesasColors.menuLateral,
        indicatorColor: cs.primaryContainer,
        selectedIconTheme: IconThemeData(color: cs.primary),
        unselectedIconTheme: IconThemeData(
          color: isDark
              ? ForesasColors.textoSecundarioOscuro
              : ForesasColors.seleccionActiva,
        ),
        selectedLabelTextStyle: TextStyle(
          color: cs.primary,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
        unselectedLabelTextStyle: TextStyle(
          color: isDark
              ? ForesasColors.textoSecundarioOscuro
              : ForesasColors.seleccionActiva,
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
        backgroundColor: cs.surfaceContainerLow,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        showDragHandle: true,
        dragHandleColor: cs.outlineVariant,
      ),

      // Dialogs
      dialogTheme: DialogThemeData(
        backgroundColor: cs.surfaceContainerLow,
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
