import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/recuperacion_provider.dart';
import 'cambio_clave_screen.dart';

class ValidarTokenScreen extends StatefulWidget {
  final String correo;

  const ValidarTokenScreen({super.key, required this.correo});

  @override
  State<ValidarTokenScreen> createState() => _ValidarTokenScreenState();
}

class _ValidarTokenScreenState extends State<ValidarTokenScreen> {
  static const int _longitud = 6;
  late final List<TextEditingController> _ctrls;
  late final List<FocusNode> _nodes;

  @override
  void initState() {
    super.initState();
    _ctrls = List.generate(_longitud, (_) => TextEditingController());
    _nodes = List.generate(_longitud, (_) => FocusNode());
  }

  @override
  void dispose() {
    for (final c in _ctrls) {
      c.dispose();
    }
    for (final n in _nodes) {
      n.dispose();
    }
    super.dispose();
  }

  String get _codigoActual => _ctrls.map((c) => c.text.trim()).join();

  void _onChanged(int index, String value) {
    final soloDigitos = value.replaceAll(RegExp(r'\D'), '');
    if (soloDigitos.length > 1) {
      // Soporte de pegado de múltiples dígitos (ej. "123456")
      for (int i = 0; i < _longitud; i++) {
        final target = index + i;
        if (target >= _longitud) break;
        if (i < soloDigitos.length) {
          _ctrls[target].text = soloDigitos[i];
          _ctrls[target].selection = const TextSelection.collapsed(offset: 1);
        }
      }
      final nextIndex = (index + soloDigitos.length).clamp(0, _longitud - 1);
      _nodes[nextIndex].requestFocus();
      return;
    }

    if (soloDigitos != value) {
      _ctrls[index].text = soloDigitos;
      _ctrls[index].selection = TextSelection.collapsed(
        offset: soloDigitos.length,
      );
    }

    if (soloDigitos.length == 1 && index < _longitud - 1) {
      _nodes[index + 1].requestFocus();
    }
  }

  void _onKeyEvent(int index, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _ctrls[index].text.isEmpty &&
        index > 0) {
      _nodes[index - 1].requestFocus();
    }
  }

  Future<void> _validar() async {
    final codigo = _codigoActual;
    final prov = context.read<RecuperacionProvider>();
    final ok = await prov.validarToken(widget.correo, codigo);
    if (!mounted) return;

    if (ok) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CambioClaveScreen(
            correo: widget.correo,
            codigo: codigo,
          ),
        ),
      );
    } else {
      _nodes.first.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final prov = context.watch<RecuperacionProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Verificar código')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(Icons.verified_user_outlined, size: 64, color: cs.primary),
                const SizedBox(height: 12),
                Text(
                  'Ingresa el código de 6 dígitos',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Enviado al correo registrado: ${widget.correo}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(_longitud, (i) {
                    return SizedBox(
                      width: 48,
                      child: KeyboardListener(
                        focusNode: FocusNode(skipTraversal: true),
                        onKeyEvent: (e) => _onKeyEvent(i, e),
                        child: TextField(
                          controller: _ctrls[i],
                          focusNode: _nodes[i],
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            counterText: '',
                            contentPadding: EdgeInsets.symmetric(vertical: 14),
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          onChanged: (v) => _onChanged(i, v),
                          onSubmitted: (_) {
                            if (i == _longitud - 1) _validar();
                          },
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 20),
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
                  onPressed: prov.loading ? null : _validar,
                  child: prov.loading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Validar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
