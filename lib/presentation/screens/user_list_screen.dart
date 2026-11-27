import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/user_entity.dart';
import '../providers/user_provider.dart';

class UserListScreen extends StatefulWidget {
  const UserListScreen({super.key});

  @override
  State<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();

  /// id del usuario que se esta editando (null = creando uno nuevo).
  String? _editingUserId;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  void _showUserDialog({UserEntity? user}) {
    _editingUserId = user?.id;
    _nameController.text = user?.name ?? '';
    _emailController.text = user?.email ?? '';
    _ageController.text = user != null ? '${user.age}' : '';

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(user == null ? 'Crear usuario' : 'Editar usuario'),
        content: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nombre',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Ingrese el nombre'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => (value == null || !value.contains('@'))
                    ? 'Ingrese un email válido'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ageController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Edad',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final int? parsed = int.tryParse(value ?? '');
                  if (parsed == null || parsed <= 0) {
                    return 'Ingrese una edad válida';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => _saveUser(dialogContext),
            child: Text(user == null ? 'Crear' : 'Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveUser(BuildContext dialogContext) async {
    if (!_formKey.currentState!.validate()) return;

    final String name = _nameController.text.trim();
    final String email = _emailController.text.trim();
    // int.tryParse evita el crash si el usuario escribe texto en la edad.
    final int age = int.tryParse(_ageController.text.trim()) ?? 0;

    final UserProvider userProvider = Provider.of<UserProvider>(
      context,
      listen: false,
    );

    if (_editingUserId == null) {
      final bool ok = await userProvider.addUser(
        UserEntity(id: null, name: name, email: email, age: age),
      );
      if (!dialogContext.mounted) return;
      Navigator.of(dialogContext).pop();
      if (!mounted) return;
      _showSnackBar(
        ok
            ? 'Usuario creado correctamente'
            : 'Error al crear: ${userProvider.lastError}',
        ok,
      );
    } else {
      final bool ok = await userProvider.updateExistingUser(
        UserEntity(id: _editingUserId, name: name, email: email, age: age),
      );
      if (!dialogContext.mounted) return;
      Navigator.of(dialogContext).pop();
      if (!mounted) return;
      _showSnackBar(
        ok
            ? 'Usuario actualizado correctamente'
            : 'Error al actualizar: ${userProvider.lastError}',
        ok,
      );
    }
  }

  Future<void> _confirmDelete(UserEntity user) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar usuario'),
        content: Text('¿Seguro que deseas eliminar a "${user.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final UserProvider userProvider = Provider.of<UserProvider>(
      context,
      listen: false,
    );
    final bool ok = await userProvider.deleteUser(user.id!);
    if (!mounted) return;
    _showSnackBar(
      ok ? 'Usuario eliminado' : 'Error al eliminar: ${userProvider.lastError}',
      ok,
    );
  }

  void _showSnackBar(String message, bool success) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final UserProvider userProvider = context.watch<UserProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('Usuarios (${userProvider.users.length})'),
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showUserDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo'),
      ),
      body: _buildBody(userProvider),
    );
  }

  Widget _buildBody(UserProvider userProvider) {
    // Carga inicial (todavia no hay usuarios en memoria).
    if (userProvider.isLoading && userProvider.users.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    // Fallo de red / API sin datos en memoria: pantalla de error con reintento.
    if (userProvider.lastError != null && userProvider.users.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
              const SizedBox(height: 12),
              const Text('No se pudo conectar con la API'),
              const SizedBox(height: 4),
              Text(
                userProvider.lastError ?? '',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: userProvider.loadUsers,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    if (userProvider.users.isEmpty) {
      return const Center(
        child: Text('No hay usuarios. Toca "Nuevo" para crear uno.'),
      );
    }

    return ListView.builder(
      itemCount: userProvider.users.length,
      itemBuilder: (context, index) {
        final UserEntity user = userProvider.users[index];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ListTile(
            leading: CircleAvatar(
              child: Text(
                user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
              ),
            ),
            title: Text(user.name),
            subtitle: Text('${user.email} - ${user.age} años'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.blue),
                  tooltip: 'Editar',
                  onPressed: () => _showUserDialog(user: user),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  tooltip: 'Eliminar',
                  onPressed: () => _confirmDelete(user),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
