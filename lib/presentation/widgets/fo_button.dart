import 'package:material_ui/material_ui.dart';

/// Botón principal relleno con spinner de carga incorporado.
/// Siempre ocupa el ancho disponible (usa dentro de un widget con ancho finito).
class FoFilledButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool loading;
  final Color? backgroundColor;

  const FoFilledButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.loading = false,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bg = backgroundColor ?? cs.primary;

    Widget child = loading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: cs.onPrimary,
            ),
          )
        : (icon != null
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18),
                  const SizedBox(width: 8),
                  Text(label),
                ],
              )
            : Text(label));

    return SizedBox(
      width: double.infinity,
      height: 48,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(backgroundColor: bg),
        child: child,
      ),
    );
  }
}

/// Botón delineado con icono opcional, ancho completo.
class FoOutlinedButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color? color;

  const FoOutlinedButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: c,
          side: BorderSide(color: c),
        ),
        child: icon != null
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18),
                  const SizedBox(width: 8),
                  Text(label),
                ],
              )
            : Text(label),
      ),
    );
  }
}

/// Par de botones Cancelar / Confirmar lado a lado.
/// Siempre tiene ancho acotado; usar dentro de Column o contenedor con ancho finito.
class FoButtonRow extends StatelessWidget {
  final String cancelLabel;
  final String confirmLabel;
  final IconData? confirmIcon;
  final VoidCallback? onCancel;
  final VoidCallback? onConfirm;
  final bool loading;
  final Color? confirmColor;

  const FoButtonRow({
    super.key,
    this.cancelLabel = 'Cancelar',
    required this.confirmLabel,
    this.confirmIcon,
    this.onCancel,
    this.onConfirm,
    this.loading = false,
    this.confirmColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: FoOutlinedButton(
            label: cancelLabel,
            onPressed: onCancel ?? () => Navigator.of(context).pop(),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FoFilledButton(
            label: confirmLabel,
            icon: confirmIcon,
            loading: loading,
            onPressed: onConfirm,
            backgroundColor: confirmColor,
          ),
        ),
      ],
    );
  }
}
