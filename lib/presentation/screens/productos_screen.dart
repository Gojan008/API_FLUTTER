// ignore_for_file: use_build_context_synchronously
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../domain/entities/producto_entity.dart';
import '../providers/auth_provider.dart';
import '../providers/producto_provider.dart';
import '../widgets/widgets.dart';

class ProductosScreen extends StatefulWidget {
  const ProductosScreen({super.key});

  @override
  State<ProductosScreen> createState() => _ProductosScreenState();
}

class _ProductosScreenState extends State<ProductosScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  final _search = TextEditingController();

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

  Future<void> _toggleEstado(ProductoEntity p) async {
    final prov = context.read<ProductoProvider>();
    final nuevo = !p.estado;
    final ok = await prov.cambiarEstado(p.idProducto, nuevo);
    if (!mounted) return;
    _snack(
      ok
          ? 'Producto ${nuevo ? 'activado' : 'inactivado'}.'
          : prov.error ?? 'Error al cambiar estado.',
      error: !ok,
    );
  }

  Future<void> _eliminar(ProductoEntity p) async {
    final confirma = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar producto'),
        content: Text('¿Eliminar el producto "${p.descripcion}"?'),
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
    final prov = context.read<ProductoProvider>();
    final ok = await prov.eliminar(p.idProducto);
    if (!mounted) return;
    _snack(
      ok ? 'Producto eliminado.' : prov.error ?? 'Error al eliminar.',
      error: !ok,
    );
  }

  void _verDetalle(ProductoEntity p) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${p.nombreCategoria} — ${p.tipoProducto}'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _filaDetalle('Presentación', p.presentacion),
              _filaDetalle('Unidad de medida', p.unidadMedida),
              if (p.pesoUnidadKg != null)
                _filaDetalle('Peso por unidad', '${p.pesoUnidadKg} kg'),
              _filaDetalle(
                'Precio compra',
                '\$${p.precioCompra.toStringAsFixed(0)}',
              ),
              _filaDetalle(
                'Precio venta detal',
                '\$${p.precioVentaDetal.toStringAsFixed(0)}',
              ),
              _filaDetalle(
                'Precio venta mayorista',
                '\$${p.precioVentaMayorista.toStringAsFixed(0)}',
              ),
              _filaDetalle(
                'Stock mínimo',
                '${p.stockMinimo.toStringAsFixed(0)} ${p.unidadMedida}',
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
              width: 140,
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

  void _dialogoProducto({ProductoEntity? producto}) {
    final formKey = GlobalKey<FormState>();
    final isEdit = producto != null;
    final prov = context.read<ProductoProvider>();

    int idCategoria =
        producto?.idCategoria ??
        (prov.categorias.isNotEmpty
            ? (prov.categorias.first['id_categoria'] as int)
            : 1);

    if (producto != null && producto.idCategoria == null) {
      final match = prov.categorias.firstWhere(
        (c) => c['nombre_categoria'] == producto.nombreCategoria,
        orElse: () => {'id_categoria': 1},
      );
      idCategoria = match['id_categoria'] as int;
    }

    String tipoProd = producto?.tipoProducto ?? 'Fresca';
    String unidadMed = producto?.unidadMedida ?? 'kg';
    final presCtrl = TextEditingController(text: producto?.presentacion ?? '');
    final pesoCtrl = TextEditingController(
      text: producto?.pesoUnidadKg != null ? '${producto!.pesoUnidadKg}' : '',
    );
    final pCompraCtrl = TextEditingController(
      text: producto != null ? producto.precioCompra.toStringAsFixed(0) : '0',
    );
    final pDetalCtrl = TextEditingController(
      text: producto != null
          ? producto.precioVentaDetal.toStringAsFixed(0)
          : '0',
    );
    final pMayCtrl = TextEditingController(
      text: producto != null
          ? producto.precioVentaMayorista.toStringAsFixed(0)
          : '0',
    );
    final stockMinCtrl = TextEditingController(
      text: producto != null ? producto.stockMinimo.toStringAsFixed(0) : '5',
    );

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Editar producto' : 'Nuevo producto'),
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
                      FoDropdown<int>(
                        value: idCategoria,
                        label: 'Categoría *',
                        items:
                            (prov.categorias.isNotEmpty
                                    ? prov.categorias
                                    : [
                                        {
                                          'id_categoria': 1,
                                          'nombre_categoria': 'Calibre 1',
                                        },
                                        {
                                          'id_categoria': 2,
                                          'nombre_categoria': 'Calibre 2',
                                        },
                                        {
                                          'id_categoria': 3,
                                          'nombre_categoria': 'Calibre 3',
                                        },
                                        {
                                          'id_categoria': 4,
                                          'nombre_categoria': 'Jumbo',
                                        },
                                      ])
                                .map(
                                  (c) => DropdownMenuItem<int>(
                                    value: c['id_categoria'] as int,
                                    child: Text(
                                      c['nombre_categoria'].toString(),
                                    ),
                                  ),
                                )
                                .toList(),
                        onChanged: (v) {
                          if (v != null) setDialogState(() => idCategoria = v);
                        },
                      ),
                      const SizedBox(height: 12),
                      FoDropdown<String>(
                        value: tipoProd,
                        label: 'Tipo de producto *',
                        items: const [
                          DropdownMenuItem(
                            value: 'Fresca',
                            child: Text('Fresca'),
                          ),
                          DropdownMenuItem(
                            value: 'Congelada',
                            child: Text('Congelada'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setDialogState(() => tipoProd = v);
                        },
                      ),
                      const SizedBox(height: 12),
                      FoTextField(
                        controller: presCtrl,
                        label: 'Presentación * (ej. Granel, Bolsa 1 kg)',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Presentación obligatoria'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      FoDropdown<String>(
                        value: unidadMed,
                        label: 'Unidad de medida *',
                        items: const [
                          DropdownMenuItem(value: 'kg', child: Text('kg')),
                          DropdownMenuItem(
                            value: 'bolsa',
                            child: Text('bolsa'),
                          ),
                          DropdownMenuItem(
                            value: 'bandeja',
                            child: Text('bandeja'),
                          ),
                          DropdownMenuItem(
                            value: 'unidad',
                            child: Text('unidad'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setDialogState(() => unidadMed = v);
                        },
                      ),
                      const SizedBox(height: 12),
                      FoTextField(
                        controller: pesoCtrl,
                        label: 'Peso por unidad en kg (opcional)',
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FoTextField(
                        controller: pCompraCtrl,
                        label: 'Precio de compra *',
                        keyboardType: TextInputType.number,
                        validator: (v) => double.tryParse(v ?? '') == null
                            ? 'Ingrese un valor numérico'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      FoTextField(
                        controller: pDetalCtrl,
                        label: 'Precio venta detal *',
                        keyboardType: TextInputType.number,
                        validator: (v) => double.tryParse(v ?? '') == null
                            ? 'Ingrese un valor numérico'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      FoTextField(
                        controller: pMayCtrl,
                        label: 'Precio venta mayorista *',
                        keyboardType: TextInputType.number,
                        validator: (v) => double.tryParse(v ?? '') == null
                            ? 'Ingrese un valor numérico'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      FoTextField(
                        controller: stockMinCtrl,
                        label: 'Stock mínimo *',
                        keyboardType: TextInputType.number,
                        validator: (v) => double.tryParse(v ?? '') == null
                            ? 'Ingrese un valor numérico'
                            : null,
                      ),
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
                final peso = double.tryParse(pesoCtrl.text.trim());
                final pCompra = double.parse(pCompraCtrl.text.trim());
                final pDetal = double.parse(pDetalCtrl.text.trim());
                final pMay = double.parse(pMayCtrl.text.trim());
                final sMin = double.parse(stockMinCtrl.text.trim());

                final datos = <String, dynamic>{
                  'id_categoria': idCategoria,
                  'tipo_producto': tipoProd,
                  'presentacion': presCtrl.text.trim(),
                  'unidad_medida': unidadMed,
                  'peso_unidad_kg': peso,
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
                  _snack(
                    isEdit
                        ? 'Producto actualizado con éxito.'
                        : 'Producto registrado con éxito.',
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
              backgroundColor: ForesasColors.verdeOscuro,
              foregroundColor: Colors.white,
              onPressed: _dialogoProducto,
              icon: const Icon(Icons.add_box_outlined),
              label: const Text('Nuevo producto'),
            )
          : null,
      body: Column(
        children: [
          TabBar(
            controller: _tab,
            indicatorColor: ForesasColors.verdeOscuro,
            labelColor: ForesasColors.verdeOscuro,
            unselectedLabelColor: ForesasColors.textoSecundario,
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
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                      child: FoSearchBar(
                        controller: _search,
                        hint: 'Buscar por categoría o presentación…',
                        onChanged: (v) => context
                            .read<ProductoProvider>()
                            .cargarProductos(busqueda: v),
                        onClear: () {
                          _search.clear();
                          context.read<ProductoProvider>().cargarProductos();
                        },
                      ),
                    ),
                    Expanded(
                      child: prov.loading
                          ? const FoLoadingState(label: 'Cargando productos…')
                          : prov.productos.isEmpty
                              ? const FoEmptyState(
                                  icon: Icons.inventory_2_outlined,
                                  title: 'Sin productos',
                                  subtitle: 'No hay productos registrados.',
                                )
                              : ListView.builder(
                                  padding:
                                      const EdgeInsets.fromLTRB(12, 4, 12, 80),
                                  itemCount: prov.productos.length,
                                  itemBuilder: (_, i) {
                                    final p = prov.productos[i];
                                    return Card(
                                      child: ListTile(
                                        onTap: () => _verDetalle(p),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        leading: Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            color: p.estado
                                                ? ForesasColors
                                                    .verdeOscuroContainer
                                                : cs.surfaceContainerHighest,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Center(
                                            child: Text(
                                              p.tipoProducto == 'Fresca'
                                                  ? 'F'
                                                  : 'C',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                color: p.estado
                                                    ? ForesasColors.verdeOscuro
                                                    : cs.outline,
                                              ),
                                            ),
                                          ),
                                        ),
                                        title: Text(
                                          '${p.nombreCategoria} — ${p.tipoProducto}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: p.estado
                                                ? null
                                                : ForesasColors.textoSecundario,
                                          ),
                                        ),
                                        subtitle: Padding(
                                          padding:
                                              const EdgeInsets.only(top: 3),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '${p.presentacion} · ${p.unidadMedida} · Stock mín: ${p.stockMinimo.toStringAsFixed(0)}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                ),
                                              ),
                                              Text(
                                                'Detal: \$${p.precioVentaDetal.toStringAsFixed(0)}'
                                                ' | May: \$${p.precioVentaMayorista.toStringAsFixed(0)}'
                                                ' | Compra: \$${p.precioCompra.toStringAsFixed(0)}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: ForesasColors
                                                      .textoSecundario,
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
                                                    p.estado ? 'Activo' : 'Inactivo',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      color: p.estado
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
                                                          value: p.estado,
                                                          activeThumbColor:
                                                              Colors.green,
                                                          activeTrackColor:
                                                              Colors.green.shade100,
                                                          inactiveThumbColor:
                                                              Colors.red,
                                                          inactiveTrackColor:
                                                              Colors.red.shade100,
                                                          onChanged: (_) =>
                                                              _toggleEstado(p),
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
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
                                                      Icons.visibility,
                                                      color: Colors.blue,
                                                      size: 20,
                                                    ),
                                                    tooltip: 'Ver',
                                                    onPressed: () =>
                                                        _verDetalle(p),
                                                  ),
                                                  if (puedeEditar)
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
                                                      tooltip: 'Editar',
                                                      onPressed: () =>
                                                          _dialogoProducto(
                                                        producto: p,
                                                      ),
                                                    ),
                                                  if (puedeEditar)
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
                                                          _eliminar(p),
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

                // ── Stock ──
                prov.loading
                    ? const FoLoadingState(label: 'Cargando stock…')
                    : prov.stockList.isEmpty
                        ? const FoEmptyState(
                            icon: Icons.inventory_outlined,
                            title: 'Sin stock',
                            subtitle: 'No hay registros de stock disponibles.',
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
                            itemCount: prov.stockList.length,
                            itemBuilder: (_, i) {
                              final s = prov.stockList[i];
                              return Card(
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                  title: Text(
                                    '${s.nombreCategoria} — ${s.tipoProducto}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${s.presentacion} · Vencido: '
                                    '${s.stockVencido.toStringAsFixed(1)} ${s.unidadMedida}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: ForesasColors.textoSecundario,
                                    ),
                                  ),
                                  trailing: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        '${s.stockVendible.toStringAsFixed(1)} ${s.unidadMedida}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: s.stockBajo
                                              ? Theme.of(context)
                                                  .colorScheme
                                                  .error
                                              : ForesasColors.verdeOscuro,
                                        ),
                                      ),
                                      if (s.stockBajo)
                                        Text(
                                          'Stock bajo',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .error,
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
