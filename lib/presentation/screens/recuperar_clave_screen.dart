import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/auth_validators.dart';
import '../providers/recuperacion_provider.dart';
import 'validar_token_screen.dart';

class RecuperarClaveScreen extends StatefulWidget {
  const RecuperarClaveScreen({super.key});

  @override
  State<RecuperarClaveScreen> createState() => _RecuperarClaveScreenState();
}

class _RecuperarClaveScreenState extends State<RecuperarClaveScreen> {
  final _formKey = GlobalKey<FormState>();
  final _correoCtrl = TextEditingController();
  bool _enviado = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<RecuperacionProvider>().limpiar();
    });
  }

  @override
  void dispose() {
    _correoCtrl.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!_formKey.currentState!.validate()) return;
    final prov = context.read<RecuperacionProvider>();
    final ok = await prov.solicitarCodigo(_correoCtrl.text.trim());
    if (!mounted) return;
    if (ok) {
      setState(() => _enviado = true);
    }
  }

  void _continuar() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ValidarTokenScreen(
          correo: _correoCtrl.text.toLowerCase().trim(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final prov = context.watch<RecuperacionProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Recuperar clave')),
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
                  Icon(Icons.lock_reset_rounded, size: 64, color: cs.primary),
                  const SizedBox(height: 12),
                  Text(
                    'Recuperación de contraseña',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ingresa tu correo registrado para recibir un código de 6 dígitos.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _correoCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Ingresar usuario',
                      hintText: 'correo@ejemplo.com',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: AuthValidators.validarCorreo,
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
                  if (prov.mensaje != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: cs.primaryContainer.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        prov.mensaje!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: cs.onSurface),
                      ),
                    ),
                  if (prov.codigoDesarrollo != null &&
                      prov.codigoDesarrollo!.trim().isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.2),
                        border: Border.all(color: Colors.amber.shade700),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Código de desarrollo: ${prov.codigoDesarrollo}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                  FilledButton(
                    onPressed: prov.loading ? null : _enviar,
                    child: prov.loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Recuperar clave'),
                  ),
                  if (_enviado) ...[
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _continuar,
                      child: const Text('Continuar'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
