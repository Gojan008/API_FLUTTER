import 'package:material_ui/material_ui.dart';

/// Logo de la fresa.
/// Si se pasa [assetPath] Y el asset está registrado en pubspec.yaml,
/// muestra la imagen; en cualquier otro caso (o en ausencia de asset)
/// muestra el emoji 🍓 como fallback sin lanzar errores 404.
///
/// Por defecto [assetPath] es null para evitar un 404 en Flutter Web
/// cuando el archivo PNG no está incluido en los assets del proyecto.
class StrawberryLogo extends StatelessWidget {
  final double size;
  final String? assetPath;

  const StrawberryLogo({
    super.key,
    this.size = 56,
    this.assetPath, // null por defecto → siempre usa el fallback emoji
  });

  @override
  Widget build(BuildContext context) {
    if (assetPath != null) {
      return Image.asset(
        assetPath!,
        width: size,
        height: size,
        fit: BoxFit.contain,
        // errorBuilder captura cualquier fallo de carga sin romper el árbol
        errorBuilder: (_, _, _) => _FallbackStrawberry(size: size),
      );
    }
    return _FallbackStrawberry(size: size);
  }
}

class _FallbackStrawberry extends StatelessWidget {
  final double size;
  const _FallbackStrawberry({required this.size});

  @override
  Widget build(BuildContext context) {
    return Text('🍓', style: TextStyle(fontSize: size * 0.85, height: 1.0));
  }
}
