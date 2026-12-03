import 'package:material_ui/material_ui.dart';
import '../../core/app_theme.dart';

/// Estado vacío genérico (sin datos, sin resultados de búsqueda, etc.).
class FoEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const FoEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                color: ForesasColors.verdeOscuroContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icon, size: 36, color: ForesasColors.verdeOscuro),
            ),
            const SizedBox(height: 16),
            Text(title,
                style: tt.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: ForesasColors.textoPrincipal),
                textAlign: TextAlign.center),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!,
                  style: tt.bodySmall?.copyWith(
                      color: ForesasColors.textoSecundario),
                  textAlign: TextAlign.center),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              FilledButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Spinner de carga centrado con fondo transparente.
class FoLoadingState extends StatelessWidget {
  final String? label;
  const FoLoadingState({super.key, this.label});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(
            color: ForesasColors.verdeNatural,
            strokeWidth: 3,
          ),
          if (label != null) ...[
            const SizedBox(height: 12),
            Text(label!,
                style: TextStyle(
                    color: ForesasColors.textoSecundario, fontSize: 13)),
          ],
        ],
      ),
    );
  }
}

/// Barra de búsqueda estandarizada.
/// Nunca usa isDense; contentPadding viene del tema global.
class FoSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final void Function(String) onChanged;
  final VoidCallback? onClear;

  const FoSearchBar({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: controller.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, size: 18),
                onPressed: onClear,
              )
            : null,
      ),
    );
  }
}
