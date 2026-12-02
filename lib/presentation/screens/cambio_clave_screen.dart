import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/auth_validators.dart';
import '../providers/recuperacion_provider.dart';
import 'login_screen.dart';

class CambioClaveScreen extends StatefulWidget {
  final String correo;
  final String codigo;

  const CambioClaveScreen({
    super.key,
    required this.correo,
    required this.codigo,
  });

  @override
  State<CambioClaveScreen> createState() => _CambioClaveScreenState();
}

class _CambioClaveScreenState extends State<CambioClaveScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nuevaCtrl = TextEditingController();
  final _confirmarCtrl = TextEditingController();
  bool _verNueva = false;
  bool _verConfirmar = false;

  @override
  void dispose() {
    _nuevaCtrl.dispose();
    _confirmarCtrl.dispose();
    super.dispose();
  }

  Future<void> _actualizar() async {
    if (!_formKey.currentState!.validate()) return;
    final prov = context.read<RecuperacionProvider>();
    final ok = await prov.cambiarClave(
      correo: widget.correo,
      codigo: widget.codigo,
      nuevaContrasenia: _nuevaCtrl.text,
      confirmarContrasenia: _confirmarCtrl.text,
    );
    if (!mounted) return;

    if (ok) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.clearSnackBars();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Contraseña actualizada correctamente'),
        ),
      );
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final prov = context.watch<RecuperacionProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Nueva contraseña')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.password_rounded, size: 64, color: cs.primary),
                  const SizedBox(height: 12),
                  Text(
                    'Define tu nueva contraseña',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Mínimo 8 caracteres, al menos 1 letra y 1 número.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _nuevaCtrl,
                    obscureText: !_verNueva,
                    decoration: InputDecoration(
                      labelText: 'Ingresar nueva contraseña',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _verNueva ? Icons.visibility_off : Icons.visibility,
                        ),
                        onPressed: () => setState(() => _verNueva = !_verNueva),
                      ),
                    ),
                    validator: AuthValidators.validarContrasenia,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _confirmarCtrl,
                    obscureText: !_verConfirmar,
                    decoration: InputDecoration(
                      labelText: 'Confirmar contraseña',
                      prefixIcon: const Icon(Icons.lock_reset_outlined),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _verConfirmar
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                        onPressed: () =>
                            setState(() => _verConfirmar = !_verConfirmar),
                      ),
                    ),
                    validator: (v) =>
                        AuthValidators.validarConfirmacion(_nuevaCtrl.text, v),
                    onFieldSubmitted: (_) => _actualizar(),
                  ),
                  const SizedBox(height: 16),
                  if (prov.error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        prov.error!,
                        style: TextStyle(color: cs.error),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  FilledButton(
                    onPressed: prov.loading ? null : _actualizar,
                    child: prov.loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Actualizar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
