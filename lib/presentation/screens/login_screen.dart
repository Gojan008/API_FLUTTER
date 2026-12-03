import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/widgets.dart';
import 'home_screen.dart';
import 'recuperar_clave_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _correoCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _verPass = false;

  @override
  void dispose() {
    _correoCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.login(_correoCtrl.text.trim(), _passCtrl.text);
    if (!mounted) return;
    if (ok) {
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final auth = context.watch<AuthProvider>();
    final size = MediaQuery.of(context).size;
    final isWide = size.width >= 800;

    return Scaffold(
      backgroundColor: ForesasColors.fondo,
      body: isWide ? _buildWide(cs, auth) : _buildNarrow(cs, auth),
    );
  }

  // ── Layout móvil (< 800 px) ──────────────────────────────
  Widget _buildNarrow(ColorScheme cs, AuthProvider auth) {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: _FormCard(
              formKey: _formKey,
              correoCtrl: _correoCtrl,
              passCtrl: _passCtrl,
              verPass: _verPass,
              onTogglePass: () => setState(() => _verPass = !_verPass),
              error: auth.error,
              loading: auth.loading,
              onLogin: _login,
              onRecuperar: _irARecuperar,
            ),
          ),
        ),
      ),
    );
  }

  // ── Layout escritorio (≥ 800 px) ─────────────────────────
  Widget _buildWide(ColorScheme cs, AuthProvider auth) {
    return Row(
      children: [
        // Panel izquierdo decorativo
        Expanded(
          child: Container(
            color: ForesasColors.verdeOscuro,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(48),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: ForesasColors.verdeNatural.withAlpha(60),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.local_florist_rounded,
                        size: 44,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Fresas del Oriente',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Comercializadora · Plaza Minorista · Medellín',
                      style: TextStyle(
                        color: Colors.white.withAlpha(180),
                        fontSize: 13,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Panel derecho con formulario
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(48),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: _FormCard(
                  formKey: _formKey,
                  correoCtrl: _correoCtrl,
                  passCtrl: _passCtrl,
                  verPass: _verPass,
                  onTogglePass: () => setState(() => _verPass = !_verPass),
                  error: auth.error,
                  loading: auth.loading,
                  onLogin: _login,
                  onRecuperar: _irARecuperar,
                  hideHeader: true,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _irARecuperar() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const RecuperarClaveScreen()));
  }
}

// ─── Formulario de login ────────────────────────────────────
class _FormCard extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController correoCtrl;
  final TextEditingController passCtrl;
  final bool verPass;
  final VoidCallback onTogglePass;
  final String? error;
  final bool loading;
  final VoidCallback onLogin;
  final VoidCallback onRecuperar;
  final bool hideHeader;

  const _FormCard({
    required this.formKey,
    required this.correoCtrl,
    required this.passCtrl,
    required this.verPass,
    required this.onTogglePass,
    required this.error,
    required this.loading,
    required this.onLogin,
    required this.onRecuperar,
    this.hideHeader = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Form(
      key: formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!hideHeader) ...[
            Center(
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: ForesasColors.verdeOscuro,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.local_florist_rounded,
                  size: 30,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'Fresas del Oriente',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: ForesasColors.verdeOscuro,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Center(
              child: Text(
                'Plaza Minorista · Medellín',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: ForesasColors.textoSecundario),
              ),
            ),
            const SizedBox(height: 28),
          ],
          Text(
            'Iniciar sesión',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 20),

          // Correo
          TextFormField(
            controller: correoCtrl,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Correo',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: (v) => (v == null || !v.contains('@'))
                ? 'Ingrese un correo válido'
                : null,
          ),
          const SizedBox(height: 14),

          // Contraseña
          TextFormField(
            controller: passCtrl,
            obscureText: !verPass,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => onLogin(),
            decoration: InputDecoration(
              labelText: 'Contraseña',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(
                  verPass
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                ),
                onPressed: onTogglePass,
              ),
            ),
            validator: (v) =>
                (v == null || v.isEmpty) ? 'Ingrese la contraseña' : null,
          ),

          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: cs.error, size: 16),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      error!,
                      style: TextStyle(color: cs.error, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 20),
          FoFilledButton(
            label: 'Ingresar',
            icon: Icons.login,
            loading: loading,
            onPressed: onLogin,
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: onRecuperar,
              child: const Text('¿Olvidaste tu contraseña?'),
            ),
          ),
        ],
      ),
    );
  }
}
