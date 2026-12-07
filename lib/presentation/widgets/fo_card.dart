import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';

// ─────────────────────────────────────────────────────────────
// Tarjeta de estadística (Dashboard)
// ─────────────────────────────────────────────────────────────
class FoStatCard extends StatelessWidget {
  final String label;
  final String value;
  final String? sub;
  final IconData icon;
  final Color? iconColor;
  final Color? iconBg;

  const FoStatCard({
    super.key,
    required this.label,
    required this.value,
    this.sub,
    required this.icon,
    this.iconColor,
    this.iconBg,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tt = theme.textTheme;
    final iconColor = this.iconColor ?? theme.colorScheme.primary;
    final iconBg = this.iconBg ?? theme.colorScheme.primaryContainer;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: tt.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: tt.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (sub != null)
                    Text(
                      sub!,
                      style: tt.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Chip de estado (En proceso / Finalizada / Registrada / Anulada)
// ─────────────────────────────────────────────────────────────
class FoEstadoChip extends StatelessWidget {
  final String estado;

  const FoEstadoChip({super.key, required this.estado});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cfg = switch (estado) {
      'Registrada' || 'Finalizada' || 'Completada' => (
        ForesasModuleColors.completado(isDark),
        isDark
            ? ForesasColors.seleccionActivaOscuro
            : ForesasModuleColors.produccionFondoApoyo,
      ),
      'En proceso' || 'Pendiente' => (
        ForesasModuleColors.enProceso(isDark),
        isDark ? const Color(0xFF46391F) : const Color(0xFFFFF2D6),
      ),
      'Anulada' || 'Cancelada' => (
        ForesasModuleColors.cancelada(isDark),
        isDark ? const Color(0xFF4A2D34) : ForesasColors.rosaFresaContainer,
      ),
      'Detenido' => (
        ForesasModuleColors.detenido(isDark),
        isDark ? const Color(0xFF4A2D34) : ForesasColors.rosaFresaContainer,
      ),
      'Por facturar' => (
        ForesasModuleColors.pendiente(isDark),
        isDark
            ? ForesasColors.fondoSecundarioOscuro
            : ForesasColors.fondoSecundario,
      ),
      _ => (
        ForesasModuleColors.pendiente(isDark),
        isDark
            ? ForesasColors.fondoSecundarioOscuro
            : ForesasColors.fondoSecundario,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: cfg.$2,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        estado,
        style: TextStyle(
          color: cfg.$1,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Encabezado de sección
// ─────────────────────────────────────────────────────────────
class FoSectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final Color? color;

  const FoSectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: tt.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: color ?? Theme.of(context).colorScheme.primary,
                letterSpacing: -0.1,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Handle del BottomSheet
// ─────────────────────────────────────────────────────────────
class FoSheetHandle extends StatelessWidget {
  const FoSheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 36,
        height: 4,
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.outlineVariant,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}
