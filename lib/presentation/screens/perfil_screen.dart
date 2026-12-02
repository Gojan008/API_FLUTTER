import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;

import '../providers/auth_provider.dart';

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _apellidoCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();

  bool _editando = false;
  String? _fotoPreviewBase64; // base64 puro (sin prefijo data:)

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>().auth;
    _nombreCtrl.text = auth?.nombre ?? '';
    _apellidoCtrl.text = auth?.apellido ?? '';
    _telefonoCtrl.text = auth?.telefono ?? '';
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _apellidoCtrl.dispose();
    _telefonoCtrl.dispose();
    super.dispose();
  }

  // Selección de imagen por URL en web (input tipo file no está disponible sin
  // paquetes externos; usamos un campo de texto para la URL en web y conversión
  // a base64 para almacenamiento compacto).
  Future<void> _seleccionarFoto() async {
    // En web solicitamos URL directa; en producción se puede cambiar a file_picker.
    final ctrl = TextEditingController();
    final url = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('URL de la foto de perfil'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'https://...',
            border: OutlineInputBorder(),
          ),
          keyboardType: TextInputType.url,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Usar URL'),
          ),
        ],
      ),
    );

    if (url == null || url.isEmpty) return;

    // Descargar y convertir a base64 para persistirla independiente del origen
    try {
      final resp = await http.get(Uri.parse(url));
      if (resp.statusCode == 200) {
        final b64 = base64Encode(resp.bodyBytes);
        final mime = resp.headers['content-type'] ?? 'image/jpeg';
        setState(() => _fotoPreviewBase64 = 'data:$mime;base64,$b64');
      } else {
        if (mounted) _snack('No se pudo descargar la imagen.', error: true);
      }
    } catch (e) {
      if (mounted) _snack('Error al cargar la imagen: $e', error: true);
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    final datos = <String, dynamic>{
      'nombre': _nombreCtrl.text.trim(),
      'apellido': _apellidoCtrl.text.trim(),
      'telefono': _telefonoCtrl.text.trim().isEmpty
          ? null
          : _telefonoCtrl.text.trim(),
    };
    if (_fotoPreviewBase64 != null) {
      datos['foto_url'] = _fotoPreviewBase64;
    }

    final ok = await context.read<AuthProvider>().actualizarPerfil(datos);
    if (!mounted) return;
    if (ok) {
      setState(() {
        _editando = false;
        _fotoPreviewBase64 = null;
      });
      _snack('Perfil actualizado correctamente.');
    } else {
      _snack(
        context.read<AuthProvider>().error ?? 'Error al guardar.',
        error: true,
      );
    }
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: error ? Theme.of(context).colorScheme.error : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final u = auth.auth;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi perfil'),
        actions: [
          if (!_editando)
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Editar perfil',
              onPressed: () => setState(() => _editando = true),
            ),
          if (_editando)
            TextButton(
              onPressed: () => setState(() {
                _editando = false;
                _fotoPreviewBase64 = null;
                _nombreCtrl.text = u?.nombre ?? '';
                _apellidoCtrl.text = u?.apellido ?? '';
                _telefonoCtrl.text = u?.telefono ?? '';
              }),
              child: const Text('Cancelar'),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  // ── Avatar ──
                  GestureDetector(
                    onTap: _editando ? _seleccionarFoto : null,
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        _buildAvatar(u, cs),
                        if (_editando)
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: cs.primary,
                            child: const Icon(
                              Icons.camera_alt,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Chip de rol
                  Chip(
                    label: Text(u?.rol ?? ''),
                    backgroundColor: cs.primaryContainer,
                    labelStyle: TextStyle(color: cs.onPrimaryContainer),
                  ),
                  const SizedBox(height: 24),

                  // ── Campos ──
                  if (_editando) ...[
                    _campo(
                      ctrl: _nombreCtrl,
                      label: 'Nombre',
                      icon: Icons.person,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'El nombre es obligatorio'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    _campo(
                      ctrl: _apellidoCtrl,
                      label: 'Apellido',
                      icon: Icons.person_outline,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'El apellido es obligatorio'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    _campo(
                      ctrl: _telefonoCtrl,
                      label: 'Teléfono / Celular',
                      icon: Icons.phone,
                      keyboard: TextInputType.phone,
                      validator: (v) {
                        if (v == null || v.isEmpty) return null;
                        if (v.length > 15) return 'Máximo 15 caracteres';
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),
                    // Correo — solo lectura
                    _infoTile(
                      label: 'Correo',
                      valor: u?.correo ?? '',
                      icon: Icons.email_outlined,
                    ),
                  ] else ...[
                    _infoTile(
                      label: 'Nombre',
                      valor: u?.nombre ?? '—',
                      icon: Icons.person,
                    ),
                    _infoTile(
                      label: 'Apellido',
                      valor: u?.apellido ?? '—',
                      icon: Icons.person_outline,
                    ),
                    _infoTile(
                      label: 'Correo',
                      valor: u?.correo ?? '—',
                      icon: Icons.email_outlined,
                    ),
                    _infoTile(
                      label: 'Teléfono',
                      valor: (u?.telefono?.isNotEmpty == true)
                          ? u!.telefono!
                          : 'No registrado',
                      icon: Icons.phone,
                    ),
                  ],

                  const SizedBox(height: 32),

                  if (_editando)
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: auth.loadingPerfil ? null : _guardar,
                        child: auth.loadingPerfil
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Guardar cambios'),
                      ),
                    ),

                  const Divider(height: 48),

                  // Botón de cerrar sesión siempre visible
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.logout),
                      label: const Text('Cerrar sesión'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: cs.error,
                        side: BorderSide(color: cs.error),
                      ),
                      onPressed: () async {
                        final nav = Navigator.of(context);
                        await context.read<AuthProvider>().logout();
                        nav.pushNamedAndRemoveUntil('/', (r) => false);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(dynamic u, ColorScheme cs) {
    // Prioridad: preview local > foto persistida > iniciales
    if (_fotoPreviewBase64 != null) {
      Uint8List? bytes;
      try {
        final b64 = _fotoPreviewBase64!.contains(',')
            ? _fotoPreviewBase64!.split(',').last
            : _fotoPreviewBase64!;
        bytes = base64Decode(b64);
      } catch (_) {}
      if (bytes != null) {
        return CircleAvatar(
          radius: 52,
          backgroundImage: MemoryImage(bytes),
          backgroundColor: cs.primaryContainer,
        );
      }
    }

    final foto = u?.fotoUrl as String?;
    if (foto != null && foto.isNotEmpty) {
      if (foto.startsWith('data:')) {
        try {
          final b64 = foto.split(',').last;
          final bytes = base64Decode(b64);
          return CircleAvatar(
            radius: 52,
            backgroundImage: MemoryImage(bytes),
            backgroundColor: cs.primaryContainer,
          );
        } catch (_) {}
      }
      return CircleAvatar(
        radius: 52,
        backgroundImage: NetworkImage(foto),
        backgroundColor: cs.primaryContainer,
      );
    }

    final inicial = (u?.nombre as String? ?? '').isNotEmpty
        ? (u!.nombre as String)[0].toUpperCase()
        : '?';
    return CircleAvatar(
      radius: 52,
      backgroundColor: cs.primaryContainer,
      child: Text(
        inicial,
        style: TextStyle(fontSize: 36, color: cs.onPrimaryContainer),
      ),
    );
  }

  Widget _campo({
    required TextEditingController ctrl,
    required String label,
    required IconData icon,
    TextInputType keyboard = TextInputType.text,
    String? Function(String?)? validator,
  }) => TextFormField(
    controller: ctrl,
    keyboardType: keyboard,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: const OutlineInputBorder(),
    ),
    validator: validator,
  );

  Widget _infoTile({
    required String label,
    required String valor,
    required IconData icon,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
            Text(valor, style: const TextStyle(fontSize: 15)),
          ],
        ),
      ],
    ),
  );
}
