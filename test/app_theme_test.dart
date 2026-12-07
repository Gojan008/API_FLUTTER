import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:api_rest/core/app_theme.dart';

void main() {
  test('el tema claro usa la paleta global y de módulos', () {
    final theme = AppTheme.light();

    expect(theme.scaffoldBackgroundColor, const Color(0xFFF6F8F5));
    expect(theme.colorScheme.primary, const Color(0xFF244D3D));
    expect(theme.colorScheme.secondary, const Color(0xFF6D9F78));
    expect(theme.colorScheme.tertiary, const Color(0xFFD96876));
    expect(theme.colorScheme.onSurface, const Color(0xFF25342C));
    expect(theme.cardTheme.color, Colors.white);
    expect(
      ForesasModuleColors.produccionPrimary(false),
      const Color(0xFF285C43),
    );
    expect(
      ForesasModuleColors.ventasPrimary(false),
      const Color(0xFFC94F62),
    );
  });

  test('el tema oscuro actualiza superficies, textos y acentos', () {
    final theme = AppTheme.dark();

    expect(theme.scaffoldBackgroundColor, const Color(0xFF151E19));
    expect(theme.colorScheme.surfaceContainerLow, const Color(0xFF202D25));
    expect(theme.colorScheme.primary, const Color(0xFF8DBB91));
    expect(theme.colorScheme.tertiary, const Color(0xFFF08A96));
    expect(theme.colorScheme.onSurface, const Color(0xFFF2F5F1));
    expect(ForesasModuleColors.produccionPrimary(true), const Color(0xFF8DBB91));
    expect(ForesasModuleColors.ventasPrimary(true), const Color(0xFFF08A96));
  });

  test('los tamaños mínimos globales de botones mantienen ancho finito', () {
    final lightStyle = AppTheme.light().filledButtonTheme.style!;
    final darkStyle = AppTheme.dark().filledButtonTheme.style!;

    expect(lightStyle.minimumSize!.resolve({})!.width, 0);
    expect(darkStyle.minimumSize!.resolve({})!.width, 0);
  });
}
