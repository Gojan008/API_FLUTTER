// ignore_for_file: use_build_context_synchronously
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../domain/entities/cliente_entity.dart';
import '../providers/auth_provider.dart';
import '../providers/cliente_provider.dart';
import '../widgets/widgets.dart';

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
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: error ? Theme.of(context).colorScheme.error : null,
        ),
      );
  }

  void _verDetalle(ClienteEntity c) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(c.nombreCliente),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _filaDetalle('Documento', '${c.tipoDocumento} ${c.numeroDocumento}'),
              if (c.correo?.isNotEmpty == true)
                _filaDetalle('Correo', c.correo!),
              if (c.telefono?.isNotEmpty == true)
                _filaDetalle('Teléfono', c.telefono!),
              if (c.direccion?.isNotEmpty == true)
                _filaDetalle('Dirección', c.direccion!),
              if (c.nombreMunicipio?.isNotEmpty == true)
                _filaDetalle(
                  'Ubicación',
                  '${c.nombreMunicipio}${c.nombreDepartamento != null ? ', ${c.nombreDepartamento}' : ''}',
                ),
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

  Widget _filaDetalle(String label, String valor) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 96,
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  color: ForesasColors.textoSecundario,
                ),
              ),
            ),
            Expanded(
              child: Text(
                valor,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );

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
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!isEdit)
                        FoTextField(
                          controller: docCtrl,
                          label: 'Número de documento *',
                          keyboardType: TextInputType.number,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Documento obligatorio'
                              : null,
                        )
                      else
                        InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Número de documento',
                          ),
                          child: Text(cliente.numeroDocumento),
                        ),
                      const SizedBox(height: 12),
                      FoDropdown<String>(
                        value: tipoDoc,
                        label: 'Tipo de documento *',
                        items: const [
                          DropdownMenuItem(
                            value: 'CC',
                            child: Text('Cédula de Ciudadanía (CC)'),
                          ),
                          DropdownMenuItem(
                            value: 'CE',
                            child: Text('Cédula de Extranjería (CE)'),
                          ),
                          DropdownMenuItem(value: 'NIT', child: Text('NIT')),
                          DropdownMenuItem(
                            value: 'PAS',
                            child: Text('Pasaporte (PAS)'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setDialogState(() => tipoDoc = v);
                        },
                      ),
                      const SizedBox(height: 12),
                      FoTextField(
                        controller: nomCtrl,
                        label: 'Nombre o razón social *',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Nombre obligatorio'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      FoTextField(
                        controller: correoCtrl,
                        label: 'Correo electrónico',
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 12),
                      FoTextField(
                        controller: telCtrl,
                        label: 'Teléfono',
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 12),
                      FoTextField(controller: dirCtrl, label: 'Dirección'),
                    ],
                  ),
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: ForesasColors.verdeOscuro,
              ),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final nav = Navigator.of(ctx);
                final prov = context.read<ClienteProvider>();
                final datos = <String, dynamic>{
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
                  _snack(
                    isEdit
                        ? 'Cliente actualizado con éxito.'
                        : 'Cliente registrado con éxito.',
                  );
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
    final ok = await prov.cambiarEstado(c.numeroDocumento, nuevo);
    if (!mounted) return;
    _snack(
      ok
          ? 'Cliente ${nuevo ? 'activado' : 'inactivado'}.'
          : prov.error ?? 'Error al cambiar estado.',
      error: !ok,
    );
  }

  Future<void> _eliminar(ClienteEntity c) async {
    if (c.numeroDocumento == '222222222222') {
      _snack('No se puede eliminar el Cliente General / Final.', error: true);
      return;
    }
    final confirma = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar cliente'),
        content: Text('¿Eliminar al cliente "${c.nombreCliente}"?'),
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
    final prov = context.read<ClienteProvider>();
    final ok = await prov.eliminar(c.numeroDocumento);
    if (!mounted) return;
    _snack(
      ok ? 'Cliente eliminado.' : prov.error ?? 'Error al eliminar.',
      error: !ok,
    );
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
              backgroundColor: ForesasColors.verdeOscuro,
              foregroundColor: Colors.white,
              onPressed: _dialogoCliente,
              icon: const Icon(Icons.person_add_outlined),
              label: const Text('Nuevo cliente'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: FoSearchBar(
              controller: _search,
              hint: 'Buscar cliente por nombre, documento o correo…',
              onChanged: (v) =>
                  context.read<ClienteProvider>().cargar(busqueda: v),
              onClear: () {
                _search.clear();
                context.read<ClienteProvider>().cargar();
              },
            ),
          ),
          Expanded(
            child: prov.loading
                ? const FoLoadingState(label: 'Cargando clientes…')
                : prov.clientes.isEmpty
                    ? const FoEmptyState(
                        icon: Icons.people_outline,
                        title: 'Sin clientes',
                        subtitle: 'No hay clientes que coincidan.',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 80),
                        itemCount: prov.clientes.length,
                        itemBuilder: (_, i) {
                          final c = prov.clientes[i];
                          return Card(
                            child: ListTile(
                              onTap: () => _verDetalle(c),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              leading: CircleAvatar(
                                backgroundColor: c.estado
                                    ? ForesasColors.verdeOscuroContainer
                                    : cs.surfaceContainerHighest,
                                child: Text(
                                  c.nombreCliente.isNotEmpty
                                      ? c.nombreCliente[0].toUpperCase()
                                      : '?',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: c.estado
                                        ? ForesasColors.verdeOscuro
                                        : cs.outline,
                                  ),
                                ),
                              ),
                              title: Text(
                                c.nombreCliente,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: c.estado
                                      ? null
                                      : ForesasColors.textoSecundario,
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${c.tipoDocumento}: ${c.numeroDocumento}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    if (c.correo?.isNotEmpty == true)
                                      Text(
                                        c.correo!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: ForesasColors.textoSecundario,
                                        ),
                                      ),
                                    if (c.telefono?.isNotEmpty == true)
                                      Text(
                                        'Tel: ${c.telefono!}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: ForesasColors.textoSecundario,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              isThreeLine: true,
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
                                          c.estado ? 'Activo' : 'Inactivo',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: c.estado
                                                ? Colors.green.shade700
                                                : Colors.red.shade700,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        if (puedeCambiarEstado)
                                          SizedBox(
                                            width: 48,
                                            height: 24,
                                            child: FittedBox(
                                              fit: BoxFit.contain,
                                              child: Switch(
                                                value: c.estado,
                                                activeThumbColor: Colors.green,
                                                activeTrackColor:
                                                    Colors.green.shade100,
                                                inactiveThumbColor: Colors.red,
                                                inactiveTrackColor:
                                                    Colors.red.shade100,
                                                onChanged: (_) =>
                                                    _toggleEstado(c),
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
                                          onPressed: () => _verDetalle(c),
                                        ),
                                        if (puedeEditar)
                                          IconButton(
                                            constraints: const BoxConstraints(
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
                                            tooltip: 'Editar',
                                            onPressed: () =>
                                                _dialogoCliente(cliente: c),
                                          ),
                                        if (puedeEditar)
                                          IconButton(
                                            constraints: const BoxConstraints(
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
                                            onPressed: () => _eliminar(c),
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
          ),
        ],
      ),
    );
  }
}
