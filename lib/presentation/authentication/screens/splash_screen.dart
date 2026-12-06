import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../widgets/strawberry_logo.dart';

/// Splash con animación de la fresa y verificación de sesión.
/// Mientras decide (checkSession), muestra el logo animado.
class SplashScreen extends StatefulWidget {
  final Future<bool> Function() checkSession;
  final Widget loginScreen;
  final Widget dashboardScreen;

  const SplashScreen({
    super.key,
    required this.checkSession,
    required this.loginScreen,
    required this.dashboardScreen,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _decidir());
  }

  Future<void> _decidir() async {
    // Duración mínima del splash para que la animación se aprecie
    final esperaVisual = Future<void>.delayed(
      const Duration(milliseconds: 1600),
    );
    final resultado = widget.checkSession();
    await Future.wait([esperaVisual, resultado.then((_) {})]);
    if (!mounted) return;

    final autenticado = await resultado;
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, anim, _) => FadeTransition(
          opacity: anim,
          child: autenticado ? widget.dashboardScreen : widget.loginScreen,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ForesasColors.verdeOscuro,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutBack,
              builder: (_, v, child) =>
                  Transform.scale(scale: 0.6 + 0.4 * v, child: child),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(235),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const StrawberryLogo(size: 64),
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Fresas del Oriente',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Comercializadora · Plaza Minorista',
              style: TextStyle(
                color: Colors.white.withAlpha(170),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 34),
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: ForesasColors.verdeNatural,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
