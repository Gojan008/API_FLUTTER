import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/producto_entity.dart';
import '../providers/auth_provider.dart';
import '../providers/producto_provider.dart';

class ProductosScreen extends StatefulWidget {
  const ProductosScreen({super.key});

  @override
  State<ProductosScreen> createState() => _ProductosScreenState();
}

class _ProductosScreenState extends State<ProductosScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final p = context.read<ProductoProvider>();
      p.cargarProductos();
      p.cargarStock();
      p.cargarCategorias();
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

  void _dialogoProducto({ProductoEntity? producto}) {
    final formKey = GlobalKey<FormState>();
    final isEdit = producto != null;
    final prov = context.read<ProductoProvider>();

    int idCategoria = producto?.idCategoria ??
        (prov.categorias.isNotEmpty
            ? (prov.categorias.first['id_categoria'] as int)
            : 1);

    // Si viene de producto y no tenemos idCategoria, buscar por nombreCategoria
    if (producto != null && producto.idCategoria == null) {
      final match = prov.categorias.firstWhere(
        (c) => c['nombre_categoria'] == producto.nombreCategoria,
        orElse: () => {'id_categoria': 1},
      );
      idCategoria = match['id_categoria'] as int;
    }

    String tipoProd = producto?.tipoProducto ?? 'Fresca';
    final presCtrl = TextEditingController(text: producto?.presentacion ?? '');
    String unidadMed = producto?.unidadMedida ?? 'kg';
    final pesoCtrl = TextEditingController(
      text: producto?.pesoUnidadKg != null ? '${producto!.pesoUnidadKg}' : '',
    );
    final pCompraCtrl = TextEditingController(
      text: producto != null ? producto.precioCompra.toStringAsFixed(0) : '0',
    );
    final pDetalCtrl = TextEditingController(
      text: producto != null ? producto.precioVentaDetal.toStringAsFixed(0) : '0',
    );
    final pMayCtrl = TextEditingController(
      text: producto != null ? producto.precioVentaMayorista.toStringAsFixed(0) : '0',
    );
    final stockMinCtrl = TextEditingController(
      text: producto != null ? producto.stockMinimo.toStringAsFixed(0) : '5',
    );

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Editar producto' : 'Nuevo producto'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int>(
                    initialValue: idCategoria,
                    decoration: const InputDecoration(
                      labelText: 'Categoría *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: (prov.categorias.isNotEmpty
                            ? prov.categorias
                            : [
                                {'id_categoria': 1, 'nombre_categoria': 'Calibre 1'},
                                {'id_categoria': 2, 'nombre_categoria': 'Calibre 2'},
                                {'id_categoria': 3, 'nombre_categoria': 'Calibre 3'},
                                {'id_categoria': 4, 'nombre_categoria': 'Jumbo'},
                              ])
                        .map(
                          (c) => DropdownMenuItem<int>(
                            value: c['id_categoria'] as int,
                            child: Text(c['nombre_categoria'].toString()),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => idCategoria = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: tipoProd,
                    decoration: const InputDecoration(
                      labelText: 'Tipo de producto *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Fresca', child: Text('Fresca')),
                      DropdownMenuItem(value: 'Congelada', child: Text('Congelada')),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => tipoProd = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: presCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Presentación * (ej. Granel, Bolsa 1 kg)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Presentación obligatoria'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: unidadMed,
                    decoration: const InputDecoration(
                      labelText: 'Unidad de medida *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(value: 'kg', child: Text('kg')),
                      DropdownMenuItem(value: 'bolsa', child: Text('bolsa')),
                      DropdownMenuItem(value: 'bandeja', child: Text('bandeja')),
                      DropdownMenuItem(value: 'unidad', child: Text('unidad')),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => unidadMed = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: pesoCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Peso por unidad en kg (opcional)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: pCompraCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Precio de compra *',
                      border: OutlineInputBorder(),
                      isDense: true,
                      prefixText: '\$ ',
                    ),
                    validator: (v) => (double.tryParse(v ?? '') == null)
                        ? 'Ingrese un valor numérico'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: pDetalCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Precio venta detal *',
                      border: OutlineInputBorder(),
                      isDense: true,
                      prefixText: '\$ ',
                    ),
                    validator: (v) => (double.tryParse(v ?? '') == null)
                        ? 'Ingrese un valor numérico'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: pMayCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Precio venta mayorista *',
                      border: OutlineInputBorder(),
                      isDense: true,
                      prefixText: '\$ ',
                    ),
                    validator: (v) => (double.tryParse(v ?? '') == null)
                        ? 'Ingrese un valor numérico'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: stockMinCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Stock mínimo *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    validator: (v) => (double.tryParse(v ?? '') == null)
                        ? 'Ingrese un valor numérico'
                        : null,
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
                final peso = double.tryParse(pesoCtrl.text.trim());
                final pCompra = double.parse(pCompraCtrl.text.trim());
                final pDetal = double.parse(pDetalCtrl.text.trim());
                final pMay = double.parse(pMayCtrl.text.trim());
                final sMin = double.parse(stockMinCtrl.text.trim());

                final datos = {
                  'id_categoria': idCategoria,
                  'tipo_producto': tipoProd,
                  'presentacion': presCtrl.text.trim(),
                  'unidad_medida': unidadMed,
                  'peso_unidad_kg': ?peso,
                  'precio_compra': pCompra,
                  'precio_venta_detal': pDetal,
                  'precio_venta_mayorista': pMay,
                  'stock_minimo': sMin,
                };

                bool ok;
                if (isEdit) {
                  ok = await prov.editar(producto.idProducto, datos);
                } else {
                  ok = await prov.crear(datos);
                }

                if (!mounted) return;
                if (ok) {
                  nav.pop();
                  _snack(isEdit
                      ? 'Producto actualizado con éxito.'
                      : 'Producto registrado con éxito.');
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

  Future<void> _toggleEstado(ProductoEntity p) async {
    final prov = context.read<ProductoProvider>();
    final nuevo = !p.estado;
    final accion = nuevo ? 'activar' : 'inactivar';
    final confirma = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${nuevo ? 'Activar' : 'Inactivar'} producto'),
        content: Text('¿Desea $accion el producto "${p.descripcion}"?'),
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

    final ok = await prov.cambiarEstado(p.idProducto, nuevo);
    if (!mounted) return;
    if (ok) {
      _snack('Producto ${nuevo ? 'activado' : 'inactivado'} correctamente.');
    } else {
      _snack(prov.error ?? 'Error al cambiar estado.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<ProductoProvider>();
    final auth = context.watch<AuthProvider>();
    final cs = Theme.of(context).colorScheme;

    final puedeRegistrar = auth.puede('Productos', 'Registrar');
    final puedeEditar = auth.puede('Productos', 'Editar');
    final puedeCambiarEstado = auth.puede('Productos', 'Cambiar estado');

    return Scaffold(
      floatingActionButton: puedeRegistrar
          ? FloatingActionButton.extended(
              onPressed: () => _dialogoProducto(),
              icon: const Icon(Icons.add_box_outlined),
              label: const Text('Nuevo producto'),
            )
          : null,
      body: Column(
        children: [
          TabBar(
            controller: _tab,
            tabs: const [
              Tab(text: 'Catálogo'),
              Tab(text: 'Stock'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [
                // ── Catálogo ──
                prov.loading
                    ? const Center(child: CircularProgressIndicator())
                    : prov.productos.isEmpty
                        ? const Center(child: Text('No hay productos registrados.'))
                        : ListView.builder(
                            itemCount: prov.productos.length,
                            padding: const EdgeInsets.only(bottom: 80),
                            itemBuilder: (_, i) {
                              final p = prov.productos[i];
                              return Card(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: p.estado
                                        ? cs.primaryContainer
                                        : cs.surfaceContainerHighest,
                                    child: Text(
                                      p.tipoProducto == 'Fresca' ? 'F' : 'C',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: p.estado
                                            ? cs.onPrimaryContainer
                                            : cs.outline,
                                      ),
                                    ),
                                  ),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${p.nombreCategoria} — ${p.tipoProducto}',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: p.estado ? null : cs.outline,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: p.estado
                                              ? Colors.green.withValues(alpha: 0.15)
                                              : Colors.grey.withValues(alpha: 0.2),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          p.estado ? 'Activo' : 'Inactivo',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: p.estado ? Colors.green : Colors.grey,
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
                                        Text('${p.presentacion} · Unidad: ${p.unidadMedida} · Stock mín: ${p.stockMinimo.toStringAsFixed(0)}'),
                                        Text(
                                          'Detal: \$${p.precioVentaDetal.toStringAsFixed(0)} | Mayorista: \$${p.precioVentaMayorista.toStringAsFixed(0)} | Compra: \$${p.precioCompra.toStringAsFixed(0)}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: cs.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (puedeEditar)
                                        IconButton(
                                          icon: const Icon(Icons.edit_outlined),
                                          tooltip: 'Editar producto',
                                          onPressed: () => _dialogoProducto(producto: p),
                                        ),
                                      if (puedeCambiarEstado)
                                        IconButton(
                                          icon: Icon(
                                            p.estado ? Icons.block : Icons.check_circle_outline,
                                            color: p.estado ? Colors.orange : Colors.green,
                                          ),
                                          tooltip: p.estado ? 'Inactivar' : 'Activar',
                                          onPressed: () => _toggleEstado(p),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),

                // ── Stock (Intacto según requisito) ──
                prov.loading
                    ? const Center(child: CircularProgressIndicator())
                    : prov.stockList.isEmpty
                        ? const Center(child: Text('No hay registros de stock.'))
                        : ListView.builder(
                            itemCount: prov.stockList.length,
                            padding: const EdgeInsets.only(bottom: 20),
                            itemBuilder: (_, i) {
                              final s = prov.stockList[i];
                              return Card(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                child: ListTile(
                                  title: Text(
                                    '${s.nombreCategoria} — ${s.tipoProducto}',
                                  ),
                                  subtitle: Text(
                                    '${s.presentacion} · Vencido: ${s.stockVencido.toStringAsFixed(1)} ${s.unidadMedida}',
                                  ),
                                  trailing: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        '${s.stockVendible.toStringAsFixed(1)} ${s.unidadMedida}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: s.stockBajo ? cs.error : null,
                                        ),
                                      ),
                                      if (s.stockBajo)
                                        Text(
                                          'Stock bajo',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: cs.error,
                                          ),
                                        ),
                                    ],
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
