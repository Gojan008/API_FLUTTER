// ignore_for_file: use_build_context_synchronously
import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;

import '../../core/app_theme.dart';
import '../../core/app_routes.dart';
import '../providers/auth_provider.dart';
import '../providers/session_reset.dart';
import '../widgets/widgets.dart';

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
  String? _fotoPreviewBase64;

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

  Future<void> _seleccionarFoto() async {
    final ctrl = TextEditingController();
    final url = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('URL de la foto de perfil'),
        content: FoTextField(
          controller: ctrl,
          label: 'https://…',
          keyboardType: TextInputType.url,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: ForesasColors.verdeOscuro,
            ),
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Usar URL'),
          ),
        ],
      ),
    );

    if (url == null || url.isEmpty) return;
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
      if (mounted) _snack('Error: $e', error: true);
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
      if (_fotoPreviewBase64 != null) 'foto_url': _fotoPreviewBase64,
    };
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi perfil'),
        actions: [
          if (!_editando)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Editar perfil',
              onPressed: () => setState(() => _editando = true),
            )
          else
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
                        _buildAvatar(u),
                        if (_editando)
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: ForesasColors.verdeOscuro,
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
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: ForesasColors.verdeOscuroContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      u?.rol ?? '',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: ForesasColors.verdeOscuro,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // ── Campos ──
                  if (_editando) ...[
                    FoTextField(
                      controller: _nombreCtrl,
                      label: 'Nombre',
                      prefixIcon: Icons.person_outline,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'El nombre es obligatorio'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    FoTextField(
                      controller: _apellidoCtrl,
                      label: 'Apellido',
                      prefixIcon: Icons.person_outline,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'El apellido es obligatorio'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    FoTextField(
                      controller: _telefonoCtrl,
                      label: 'Teléfono / Celular',
                      prefixIcon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      validator: (v) {
                        if (v == null || v.isEmpty) return null;
                        if (v.length > 15) return 'Máximo 15 caracteres';
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),
                    _infoTile(
                      label: 'Correo',
                      valor: u?.correo ?? '',
                      icon: Icons.email_outlined,
                    ),
                  ] else ...[
                    _infoTile(
                      label: 'Nombre',
                      valor: u?.nombre ?? '—',
                      icon: Icons.person_outline,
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
                      icon: Icons.phone_outlined,
                    ),
                  ],

                  const SizedBox(height: 32),

                  if (_editando)
                    FoFilledButton(
                      label: 'Guardar cambios',
                      icon: Icons.save_outlined,
                      loading: auth.loadingPerfil,
                      backgroundColor: ForesasColors.verdeOscuro,
                      onPressed: _guardar,
                    ),

                  const Divider(height: 48),

                  FoOutlinedButton(
                    label: 'Cerrar sesión',
                    icon: Icons.logout,
                    color: Theme.of(context).colorScheme.error,
                    onPressed: () async {
                      final nav = Navigator.of(context);
                      await cerrarSesionYLimpiar(
                        context,
                        context.read<AuthProvider>(),
                      );
                      if (!mounted) return;
                      nav.pushNamedAndRemoveUntil(
                        AppRoutes.login,
                        (_) => false,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(dynamic u) {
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
          backgroundColor: ForesasColors.verdeOscuroContainer,
        );
      }
    }

    final foto = u?.fotoUrl as String?;
    if (foto != null && foto.isNotEmpty) {
      if (foto.startsWith('data:')) {
        try {
          final bytes = base64Decode(foto.split(',').last);
          return CircleAvatar(
            radius: 52,
            backgroundImage: MemoryImage(bytes),
            backgroundColor: ForesasColors.verdeOscuroContainer,
          );
        } catch (_) {}
      }
      return CircleAvatar(
        radius: 52,
        backgroundImage: NetworkImage(foto),
        backgroundColor: ForesasColors.verdeOscuroContainer,
      );
    }

    final inicial = (u?.nombre as String? ?? '').isNotEmpty
        ? (u!.nombre as String)[0].toUpperCase()
        : '?';
    return CircleAvatar(
      radius: 52,
      backgroundColor: ForesasColors.verdeOscuroContainer,
      child: Text(
        inicial,
        style: const TextStyle(
          fontSize: 36,
          fontWeight: FontWeight.w700,
          color: ForesasColors.verdeOscuro,
        ),
      ),
    );
  }

  Widget _infoTile({
    required String label,
    required String valor,
    required IconData icon,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Icon(icon, size: 20, color: ForesasColors.verdeOscuro),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: ForesasColors.textoSecundario,
              ),
            ),
            Text(
              valor,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ],
    ),
  );
}
