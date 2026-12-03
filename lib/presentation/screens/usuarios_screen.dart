import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/usuario_entity.dart';
import '../providers/auth_provider.dart';
import '../providers/usuario_provider.dart';

class UsuariosScreen extends StatefulWidget {
  const UsuariosScreen({super.key});

  @override
  State<UsuariosScreen> createState() => _UsuariosScreenState();
}

class _UsuariosScreenState extends State<UsuariosScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _tab.addListener(() {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      final prov = context.read<UsuarioRolProvider>();
      prov.cargarUsuarios();
      if (auth.puede('Roles y permisos', 'Consultar')) {
        prov.cargarRoles();
        prov.cargarPermisosDisponibles();
      }
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  void _verUsuario(UsuarioEntity u) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(u.nombreCompleto),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Correo: ${u.correo}'),
              const SizedBox(height: 8),
              Text('Rol: ${u.rol}'),
              if (u.telefono != null) ...[
                const SizedBox(height: 8),
                Text('Teléfono: ${u.telefono}'),
              ],
              const SizedBox(height: 8),
              Text('Estado: ${u.estado ? 'Activo' : 'Inactivo'}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  void _dialogoUsuario({UsuarioEntity? usuario}) {
    final formKey = GlobalKey<FormState>();
    final isEdit = usuario != null;
    final prov = context.read<UsuarioRolProvider>();

    final nomCtrl = TextEditingController(text: usuario?.nombre ?? '');
    final apeCtrl = TextEditingController(text: usuario?.apellido ?? '');
    final corCtrl = TextEditingController(text: usuario?.correo ?? '');
    final telCtrl = TextEditingController(text: usuario?.telefono ?? '');
    final passCtrl = TextEditingController();

    final roleItems = prov.roles.isNotEmpty
        ? prov.roles
            .map(
              (rol) => DropdownMenuItem<int>(
                value: rol.idRol,
                child: Text(rol.nombreRol),
              ),
            )
            .toList()
        : const [
            DropdownMenuItem(value: 1, child: Text('Administrador')),
            DropdownMenuItem(value: 2, child: Text('Operario')),
            DropdownMenuItem(value: 3, child: Text('Vendedor')),
          ];
    final desiredRoleId = usuario?.idRol ?? roleItems.first.value;
    final matchingRoles =
        roleItems.where((item) => item.value == desiredRoleId).toList();
    int? idRol = matchingRoles.length == 1 ? matchingRoles.first.value : null;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Editar usuario' : 'Nuevo usuario'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nomCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nombre *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nombre obligatorio'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: apeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Apellido *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Apellido obligatorio'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: corCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Correo electrónico *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    validator: (v) => (v == null || !v.contains('@'))
                        ? 'Correo inválido'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: telCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Teléfono',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: idRol,
                    decoration: const InputDecoration(
                      labelText: 'Rol *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: roleItems,
                    validator: (value) =>
                        value == null ? 'Selecciona un rol.' : null,
                    onChanged: (value) =>
                        setDialogState(() => idRol = value),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: passCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: isEdit
                          ? 'Contraseña (dejar en blanco para no cambiar)'
                          : 'Contraseña *',
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    validator: (v) {
                      if (!isEdit && (v == null || v.trim().length < 6)) {
                        return 'Mínimo 6 caracteres';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final nav = Navigator.of(ctx);
                final datos = {
                  'id_rol': idRol,
                  'nombre': nomCtrl.text.trim(),
                  'apellido': apeCtrl.text.trim(),
                  'correo': corCtrl.text.trim(),
                  if (telCtrl.text.trim().isNotEmpty)
                    'telefono': telCtrl.text.trim(),
                  if (passCtrl.text.trim().isNotEmpty)
                    'contrasenia': passCtrl.text.trim(),
                };

                bool ok;
                if (isEdit) {
                  ok = await prov.editarUsuario(usuario.idUsuario, datos);
                } else {
                  ok = await prov.crearUsuario(datos);
                }

                if (!mounted) return;
                if (ok) {
                  nav.pop();
                  _snack(isEdit
                      ? 'Usuario actualizado con éxito.'
                      : 'Usuario registrado con éxito.');
                } else {
                  _snack(prov.error ?? 'Error en la operación.', error: true);
                }
              },
              child: Text(isEdit ? 'Guardar' : 'Crear'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleEstadoUsuario(UsuarioEntity u) async {
    if (u.idUsuario == 1 && u.estado) {
      _snack('No se puede inactivar al usuario administrador principal.', error: true);
      return;
    }
    final prov = context.read<UsuarioRolProvider>();
    final nuevo = !u.estado;
    final ok = await prov.cambiarEstadoUsuario(u.idUsuario, nuevo);
    if (!mounted) return;
    if (ok) {
      _snack('Usuario ${nuevo ? 'activado' : 'inactivado'} correctamente.');
    } else {
      _snack(prov.error ?? 'Error al cambiar estado.', error: true);
    }
  }

  Future<void> _eliminarUsuario(UsuarioEntity u) async {
    if (u.idUsuario == 1) {
      _snack('No se puede eliminar al usuario administrador principal.', error: true);
      return;
    }
    final confirma = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar usuario'),
        content: Text('¿Eliminar al usuario "${u.nombreCompleto}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirma != true || !mounted) return;
    final prov = context.read<UsuarioRolProvider>();
    final ok = await prov.eliminarUsuario(u.idUsuario);
    if (!mounted) return;
    _snack(
      ok ? 'Usuario eliminado.' : prov.error ?? 'Error al eliminar.',
      error: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<UsuarioRolProvider>();
    final auth = context.watch<AuthProvider>();
    final cs = Theme.of(context).colorScheme;

    final puedeRegistrarUsuario = auth.puede('Usuarios', 'Registrar');
    final puedeEditarUsuario = auth.puede('Usuarios', 'Editar');
    final puedeCambiarEstadoUsuario = auth.puede('Usuarios', 'Cambiar estado');

    return Scaffold(
      floatingActionButton: (_tab.index == 0 && puedeRegistrarUsuario)
          ? FloatingActionButton.extended(
              onPressed: () => _dialogoUsuario(),
              icon: const Icon(Icons.person_add_outlined),
              label: const Text('Nuevo usuario'),
            )
          : null,
      body: Column(
        children: [
          TabBar(
            controller: _tab,
            tabs: const [
              Tab(text: 'Usuarios'),
              Tab(text: 'Roles'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [
                // ── Usuarios ──
                prov.loading
                    ? const Center(child: CircularProgressIndicator())
                    : prov.usuarios.isEmpty
                        ? const Center(child: Text('No hay usuarios registrados.'))
                        : ListView.builder(
                            itemCount: prov.usuarios.length,
                            padding: const EdgeInsets.only(bottom: 80),
                            itemBuilder: (_, i) {
                              final u = prov.usuarios[i];
                              return Card(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: u.estado
                                        ? cs.primaryContainer
                                        : cs.surfaceContainerHighest,
                                    child: Text(
                                      u.nombre.isNotEmpty
                                          ? u.nombre[0].toUpperCase()
                                          : '?',
                                      style: TextStyle(
                                        color: u.estado
                                            ? cs.onPrimaryContainer
                                            : cs.outline,
                                      ),
                                    ),
                                  ),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          u.nombreCompleto,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: u.estado ? null : cs.outline,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: u.estado
                                              ? Colors.green.withValues(alpha: 0.15)
                                              : Colors.grey.withValues(alpha: 0.2),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          u.estado ? 'Activo' : 'Inactivo',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: u.estado ? Colors.green : Colors.grey,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  subtitle: Text(
                                    '${u.correo} · Rol: ${u.rol}${u.telefono != null ? ' · Tel: ${u.telefono}' : ''}',
                                  ),
                                  trailing: SizedBox(
                                    width: 174,
                                    height: 56,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              u.estado ? 'Activo' : 'Inactivo',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: u.estado
                                                    ? Colors.green.shade700
                                                    : Colors.red.shade700,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            if (puedeCambiarEstadoUsuario)
                                              SizedBox(
                                                width: 48,
                                                height: 24,
                                                child: FittedBox(
                                                  fit: BoxFit.contain,
                                                  child: Switch(
                                                    value: u.estado,
                                                    activeThumbColor: Colors.green,
                                                    activeTrackColor:
                                                        Colors.green.shade100,
                                                    inactiveThumbColor: Colors.red,
                                                    inactiveTrackColor:
                                                        Colors.red.shade100,
                                                    onChanged: (_) =>
                                                        _toggleEstadoUsuario(u),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              constraints: const BoxConstraints(
                                                minWidth: 32,
                                                minHeight: 32,
                                              ),
                                              padding: EdgeInsets.zero,
                                              visualDensity:
                                                  VisualDensity.compact,
                                              icon: const Icon(
                                                Icons.visibility,
                                                color: Colors.blue,
                                                size: 20,
                                              ),
                                              tooltip: 'Ver',
                                              onPressed: () => _verUsuario(u),
                                            ),
                                            if (puedeEditarUsuario)
                                              IconButton(
                                                constraints:
                                                    const BoxConstraints(
                                                  minWidth: 32,
                                                  minHeight: 32,
                                                ),
                                                padding: EdgeInsets.zero,
                                                visualDensity:
                                                    VisualDensity.compact,
                                                icon: const Icon(
                                                  Icons.edit_outlined,
                                                  color: Colors.orange,
                                                  size: 20,
                                                ),
                                                tooltip: 'Editar usuario',
                                                onPressed: () =>
                                                    _dialogoUsuario(usuario: u),
                                              ),
                                            if (puedeEditarUsuario)
                                              IconButton(
                                                constraints:
                                                    const BoxConstraints(
                                                  minWidth: 32,
                                                  minHeight: 32,
                                                ),
                                                padding: EdgeInsets.zero,
                                                visualDensity:
                                                    VisualDensity.compact,
                                                icon: const Icon(
                                                  Icons.delete,
                                                  color: Colors.red,
                                                  size: 20,
                                                ),
                                                tooltip: 'Eliminar',
                                                onPressed: () =>
                                                    _eliminarUsuario(u),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),

                // ── Roles ──
                prov.loading
                    ? const Center(child: CircularProgressIndicator())
                    : prov.roles.isEmpty
                        ? const Center(child: Text('No hay roles disponibles.'))
                        : ListView.builder(
                            itemCount: prov.roles.length,
                            padding: const EdgeInsets.only(bottom: 20),
                            itemBuilder: (_, i) {
                              final r = prov.roles[i];
                              return Card(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                child: ListTile(
                                  leading: const Icon(Icons.shield_outlined),
                                  title: Text(
                                    r.nombreRol,
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text(
                                    'Estado: ${r.estado ? 'Activo' : 'Inactivo'} · Permisos asignados: ${r.permisos.length}',
                                  ),
                                  trailing: Chip(
                                    label: Text(
                                      r.estado ? 'Activo' : 'Inactivo',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: r.estado ? Colors.green : Colors.grey,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
