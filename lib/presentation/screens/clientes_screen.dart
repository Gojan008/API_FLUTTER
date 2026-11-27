import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/cliente_entity.dart';
import '../providers/auth_provider.dart';
import '../providers/cliente_provider.dart';

class ClientesScreen extends StatefulWidget {
  const ClientesScreen({super.key});

  @override
  State<ClientesScreen> createState() => _ClientesScreenState();
}

class _ClientesScreenState extends State<ClientesScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ClienteProvider>().cargar();
    });
  }

  @override
  void dispose() {
    _search.dispose();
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

  void _dialogoCliente({ClienteEntity? cliente}) {
    final formKey = GlobalKey<FormState>();
    final isEdit = cliente != null;
    final docCtrl = TextEditingController(text: cliente?.numeroDocumento ?? '');
    String tipoDoc = cliente?.tipoDocumento ?? 'CC';
    final nomCtrl = TextEditingController(text: cliente?.nombreCliente ?? '');
    final correoCtrl = TextEditingController(text: cliente?.correo ?? '');
    final telCtrl = TextEditingController(text: cliente?.telefono ?? '');
    final dirCtrl = TextEditingController(text: cliente?.direccion ?? '');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Editar cliente' : 'Nuevo cliente'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!isEdit)
                    TextFormField(
                      controller: docCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Número de documento *',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Documento obligatorio'
                          : null,
                    )
                  else
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Número de documento',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      child: Text(cliente.numeroDocumento),
                    ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: tipoDoc,
                    decoration: const InputDecoration(
                      labelText: 'Tipo de documento *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(value: 'CC', child: Text('Cédula de Ciudadanía (CC)')),
                      DropdownMenuItem(value: 'CE', child: Text('Cédula de Extranjería (CE)')),
                      DropdownMenuItem(value: 'NIT', child: Text('NIT')),
                      DropdownMenuItem(value: 'PAS', child: Text('Pasaporte (PAS)')),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => tipoDoc = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: nomCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nombre o razón social *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nombre obligatorio'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: correoCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Correo electrónico',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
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
                  TextFormField(
                    controller: dirCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Dirección',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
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
                final prov = context.read<ClienteProvider>();
                final datos = {
                  'tipo_documento': tipoDoc,
                  'nombre_cliente': nomCtrl.text.trim(),
                  if (correoCtrl.text.trim().isNotEmpty)
                    'correo': correoCtrl.text.trim(),
                  if (telCtrl.text.trim().isNotEmpty)
                    'telefono': telCtrl.text.trim(),
                  if (dirCtrl.text.trim().isNotEmpty)
                    'direccion': dirCtrl.text.trim(),
                };

                bool ok;
                if (isEdit) {
                  ok = await prov.editar(cliente.numeroDocumento, datos);
                } else {
                  datos['numero_documento'] = docCtrl.text.trim();
                  ok = await prov.crear(datos);
                }

                if (!mounted) return;
                if (ok) {
                  nav.pop();
                  _snack(isEdit
                      ? 'Cliente actualizado con éxito.'
                      : 'Cliente registrado con éxito.');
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

  Future<void> _toggleEstado(ClienteEntity c) async {
    if (c.numeroDocumento == '222222222222' && c.estado) {
      _snack('No se puede inactivar el Cliente General / Final.', error: true);
      return;
    }

    final prov = context.read<ClienteProvider>();
    final nuevo = !c.estado;
    final accion = nuevo ? 'activar' : 'inactivar';
    final confirma = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${nuevo ? 'Activar' : 'Inactivar'} cliente'),
        content: Text('¿Desea $accion al cliente "${c.nombreCliente}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(nuevo ? 'Activar' : 'Inactivar'),
          ),
        ],
      ),
    );

    if (confirma != true) return;
    if (!mounted) return;

    final ok = await prov.cambiarEstado(c.numeroDocumento, nuevo);
    if (!mounted) return;
    if (ok) {
      _snack('Cliente ${nuevo ? 'activado' : 'inactivado'} correctamente.');
    } else {
      _snack(prov.error ?? 'Error al cambiar estado.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<ClienteProvider>();
    final auth = context.watch<AuthProvider>();
    final cs = Theme.of(context).colorScheme;

    final puedeRegistrar = auth.puede('Clientes', 'Registrar');
    final puedeEditar = auth.puede('Clientes', 'Editar');
    final puedeCambiarEstado = auth.puede('Clientes', 'Cambiar estado');

    return Scaffold(
      floatingActionButton: puedeRegistrar
          ? FloatingActionButton.extended(
              onPressed: () => _dialogoCliente(),
              icon: const Icon(Icons.person_add_outlined),
              label: const Text('Nuevo cliente'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _search,
              decoration: InputDecoration(
                hintText: 'Buscar cliente por nombre, documento o correo…',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                isDense: true,
                suffixIcon: _search.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _search.clear();
                          context.read<ClienteProvider>().cargar();
                        },
                      )
                    : null,
              ),
              onChanged: (v) =>
                  context.read<ClienteProvider>().cargar(busqueda: v),
            ),
          ),
          Expanded(
            child: prov.loading
                ? const Center(child: CircularProgressIndicator())
                : prov.clientes.isEmpty
                    ? const Center(child: Text('No hay clientes registrados.'))
                    : ListView.builder(
                        itemCount: prov.clientes.length,
                        padding: const EdgeInsets.only(bottom: 80),
                        itemBuilder: (_, i) {
                          final c = prov.clientes[i];
                          return Card(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: c.estado
                                    ? cs.primaryContainer
                                    : cs.surfaceContainerHighest,
                                child: Text(
                                  c.nombreCliente.isNotEmpty
                                      ? c.nombreCliente[0].toUpperCase()
                                      : '?',
                                  style: TextStyle(
                                    color: c.estado
                                        ? cs.onPrimaryContainer
                                        : cs.outline,
                                  ),
                                ),
                              ),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      c.nombreCliente,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: c.estado ? null : cs.outline,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: c.estado
                                          ? Colors.green.withValues(alpha: 0.15)
                                          : Colors.grey.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      c.estado ? 'Activo' : 'Inactivo',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: c.estado ? Colors.green : Colors.grey,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${c.tipoDocumento}: ${c.numeroDocumento}'),
                                    if (c.correo != null && c.correo!.isNotEmpty)
                                      Text('Correo: ${c.correo!}'),
                                    if (c.telefono != null && c.telefono!.isNotEmpty)
                                      Text('Tel: ${c.telefono!}'),
                                  ],
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (puedeEditar)
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined),
                                      tooltip: 'Editar cliente',
                                      onPressed: () => _dialogoCliente(cliente: c),
                                    ),
                                  if (puedeCambiarEstado)
                                    IconButton(
                                      icon: Icon(
                                        c.estado ? Icons.block : Icons.check_circle_outline,
                                        color: c.estado ? Colors.orange : Colors.green,
                                      ),
                                      tooltip: c.estado ? 'Inactivar' : 'Activar',
                                      onPressed: () => _toggleEstado(c),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
