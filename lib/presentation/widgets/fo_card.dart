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
  final Color iconColor;
  final Color iconBg;

  const FoStatCard({
    super.key,
    required this.label,
    required this.value,
    this.sub,
    required this.icon,
    this.iconColor = ForesasColors.verdeOscuro,
    this.iconBg = ForesasColors.verdeOscuroContainer,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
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
                      color: ForesasColors.textoSecundario,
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
                        color: ForesasColors.textoSecundario,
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

  static const _config = {
    'Registrada': (_verde, _verdeC),
    'Finalizada': (_verde, _verdeC),
    'En proceso': (_naranja, _naranjaC),
    'Anulada': (_rojo, _rojoC),
  };

  static const _verde = Color(0xFF244D3D);
  static const _verdeC = Color(0xFFCDE8DC);
  static const _naranja = Color(0xFF8B4F00);
  static const _naranjaC = Color(0xFFFFE0B2);
  static const _rojo = Color(0xFFBA1A1A);
  static const _rojoC = Color(0xFFFFDAD6);

  @override
  Widget build(BuildContext context) {
    final cfg = _config[estado] ?? (_rojo, _rojoC);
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
                color: color ?? ForesasColors.verdeOscuro,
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
