// ignore_for_file: use_build_context_synchronously
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/venta_entity.dart';
import '../../domain/entities/producto_entity.dart';
import '../providers/venta_provider.dart';
import '../providers/producto_provider.dart';
import '../providers/cliente_provider.dart';
import '../providers/auth_provider.dart';

// ─────────────────────────────────────────────────────────────
// Pantalla principal de Ventas con dos pestañas:
//   - Registrar venta (maestro-detalle interactivo)
//   - Historial de ventas
// ─────────────────────────────────────────────────────────────
class VentasScreen extends StatefulWidget {
  const VentasScreen({super.key});

  @override
  State<VentasScreen> createState() => _VentasScreenState();
}

class _VentasScreenState extends State<VentasScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this, initialIndex: 0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductoProvider>()
        ..cargarProductos()
        ..cargarStock();
      context.read<ClienteProvider>().cargar();
      context.read<VentaProvider>().cargar();
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _tab.animateTo(1);
        },
        tooltip: 'Registrar nueva venta',
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          TabBar(
            controller: _tab,
            tabs: const [
              Tab(icon: Icon(Icons.list_alt), text: 'Historial'),
              Tab(icon: Icon(Icons.add_shopping_cart), text: 'Registrar'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _HistorialTab(
                  canAnular: auth.puede('Ventas', 'Anular'),
                  canEdit: auth.puede('Ventas', 'Editar'),
                ),
                const _RegistrarVentaTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Tab 1: Registrar Venta (maestro-detalle interactivo)
// ─────────────────────────────────────────────────────────────
class _RegistrarVentaTab extends StatefulWidget {
  const _RegistrarVentaTab();

  @override
  State<_RegistrarVentaTab> createState() => _RegistrarVentaTabState();
}

class _RegistrarVentaTabState extends State<_RegistrarVentaTab> {
  final _docCtrl = TextEditingController(text: '222222222222');
  final _montoCtrl = TextEditingController();
  final _ivaCtrl = TextEditingController(text: '0');
  final _descCtrl = TextEditingController(text: '0');
  String _tipoVenta = 'Detal';
  String _metodoPago = 'Efectivo';
  DateTime _fechaVenta = DateTime.now();

  // Carrito: id_producto -> cantidad (doble para fracciones)
  final Map<int, double> _carrito = {};
  final Map<int, int?> _lotesCarrito = {};
  final Map<int, List<LoteDisponibleEntity>> _lotesPorProducto = {};

  @override
  void dispose() {
    _docCtrl.dispose();
    _montoCtrl.dispose();
    _ivaCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  // ── Totales calculados en tiempo real ──
  double get _subtotal {
    final prodProv = context.read<ProductoProvider>();
    double t = 0;
    for (final e in _carrito.entries) {
      final p = prodProv.productos
          .where((x) => x.idProducto == e.key)
          .firstOrNull;
      if (p == null) continue;
      t +=
          e.value *
          (_tipoVenta == 'Mayorista'
              ? p.precioVentaMayorista
              : p.precioVentaDetal);
    }
    return t;
  }

  double get _ivaVal => double.tryParse(_ivaCtrl.text) ?? 0;
  double get _descVal => double.tryParse(_descCtrl.text) ?? 0;
  double get _total => _subtotal - _descVal + _ivaVal;

  void _agregarItem(int idProducto) {
    final stock = context.read<ProductoProvider>().stockList;
    final s = stock.where((x) => x.idProducto == idProducto).firstOrNull;
    final nueva = (_carrito[idProducto] ?? 0) + 1;
    if (s != null && nueva > s.stockVendible) {
      _snack(
        'Stock máximo disponible: ${s.stockVendible.toStringAsFixed(1)} ${s.unidadMedida}',
        error: true,
      );
      return;
    }
    setState(() => _carrito[idProducto] = nueva);
    if (!_lotesPorProducto.containsKey(idProducto)) {
      context.read<VentaProvider>().repository.listarLotes(idProducto).then((lotes) {
        if (!mounted) return;
        setState(() {
          _lotesPorProducto[idProducto] = lotes;
          _lotesCarrito[idProducto] =
              lotes.isNotEmpty ? lotes.first.idLote : null;
        });
      });
    }
  }

  void _quitarItem(int idProducto) {
    setState(() {
      final actual = _carrito[idProducto] ?? 0;
      if (actual <= 1) {
        _carrito.remove(idProducto);
      } else {
        _carrito[idProducto] = actual - 1;
      }
    });
  }

  Future<void> _registrarVenta() async {
    if (_docCtrl.text.trim().isEmpty) {
      _snack('Ingrese el documento del cliente', error: true);
      return;
    }
    if (_carrito.isEmpty) {
      _snack('Agregue al menos un producto', error: true);
      return;
    }
    final monto = double.tryParse(_montoCtrl.text.trim()) ?? 0;
    if (monto <= 0) {
      _snack('Ingrese el monto recibido', error: true);
      return;
    }
    if (monto < _total) {
      _snack(
        'Monto insuficiente (total: \$${_total.toStringAsFixed(0)})',
        error: true,
      );
      return;
    }

    final items = _carrito.entries
        .map(
          (e) => ItemVentaEntity(
            idProducto: e.key,
            cantidad: e.value,
            idLote: _lotesCarrito[e.key],
          ),
        )
        .toList();
    final pagos = [PagoVentaEntity(metodo: _metodoPago, montoRecibido: monto)];

    final ok = await context.read<VentaProvider>().crear(
      numeroDocumento: _docCtrl.text.trim(),
      tipoVenta: _tipoVenta,
      items: items,
      pagos: pagos,
      iva: _ivaVal,
      descuentoTotal: _descVal,
      fechaVenta: _fechaVenta,
    );
    if (!mounted) return;
    if (ok) {
      final v = context.read<VentaProvider>().ventaActual;
      setState(() {
        _carrito.clear();
        _montoCtrl.clear();
      });
      context.read<ProductoProvider>().cargarStock();
      _snack(
        'Venta #${v?.idVenta} registrada — Total: \$${v?.totalPagar.toStringAsFixed(0)}',
      );
    } else {
      _snack(
        context.read<VentaProvider>().error ?? 'Error al registrar',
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
    final prodProv = context.watch<ProductoProvider>();
    final ventProv = context.watch<VentaProvider>();
    final stock = prodProv.stockList;
    final cs = Theme.of(context).colorScheme;

    return Column(
      children: [
        // ── Cabecera ──
        Container(
          color: cs.surfaceContainerLow,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _docCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Documento cliente',
                          prefixIcon: Icon(Icons.person_search),
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 132,
                      child: DropdownButtonFormField<String>(
                        initialValue: _tipoVenta,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Tipo',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Detal',
                            child: Text('Detal'),
                          ),
                          DropdownMenuItem(
                            value: 'Mayorista',
                            child: Text('Mayorista'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _tipoVenta = value);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final stateContext = context;
                      final fecha = await showDatePicker(
                        context: stateContext,
                        initialDate: _fechaVenta,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now().add(
                          const Duration(days: 365),
                        ),
                      );
                      if (fecha == null || !mounted) return;
                      if (!stateContext.mounted) return;
                      final hora = await showTimePicker(
                        context: stateContext,
                        initialTime: TimeOfDay.fromDateTime(_fechaVenta),
                      );
                      if (hora == null || !mounted) return;
                      setState(() {
                        _fechaVenta = DateTime(
                          fecha.year,
                          fecha.month,
                          fecha.day,
                          hora.hour,
                          hora.minute,
                        );
                      });
                    },
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(
                      'Fecha: ${_fechaVenta.toLocal().toString().substring(0, 16)}',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // ── Carrito activo ──
        if (_carrito.isNotEmpty) _buildCarrito(cs, prodProv),

        // ── Catálogo con stock ──
        Expanded(
          child: prodProv.loading
              ? const Center(child: CircularProgressIndicator())
              : stock.isEmpty
              ? const Center(child: Text('Sin stock disponible'))
              : ListView.builder(
                  itemCount: stock.length,
                  itemBuilder: (_, i) => _buildStockTile(stock[i], cs),
                ),
        ),

        // ── Resumen financiero + pago ──
        _buildPagoPanel(cs, ventProv),
      ],
    );
  }

  Widget _buildCarrito(ColorScheme cs, ProductoProvider prodProv) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: cs.secondaryContainer.withAlpha(100),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Text(
              'Carrito (${_carrito.length} ítems)',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
          ..._carrito.entries.map((entry) {
            final p = prodProv.productos
                .where((x) => x.idProducto == entry.key)
                .firstOrNull;
            final precio = p != null
                ? (_tipoVenta == 'Mayorista'
                      ? p.precioVentaMayorista
                      : p.precioVentaDetal)
                : 0.0;
            final lotes = _lotesPorProducto[entry.key] ?? const <LoteDisponibleEntity>[];
            final loteActual = _lotesCarrito[entry.key];
            final loteNombre = lotes
                .where((l) => l.idLote == loteActual)
                .map((l) => l.numeroLote)
                .firstOrNull;
            return ListTile(
              dense: true,
              title: Text(
                p != null
                    ? '${p.nombreCategoria} ${p.tipoProducto}'
                    : 'Producto ${entry.key}',
              ),
              subtitle: Text(
                '\$${precio.toStringAsFixed(0)} / ${p?.unidadMedida ?? ""}'
                '${loteNombre != null ? ' · Lote $loteNombre' : ''}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline, size: 20),
                    onPressed: () => _quitarItem(entry.key),
                  ),
                  Text(
                    entry.value.toStringAsFixed(entry.value % 1 == 0 ? 0 : 1),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline, size: 20),
                    onPressed: () => _agregarItem(entry.key),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildStockTile(StockProductoEntity s, ColorScheme cs) {
    final sinStock = s.stockVendible <= 0;
    final enCarrito = _carrito[s.idProducto] ?? 0;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: sinStock ? Colors.grey.shade300 : cs.primaryContainer,
        child: Text(
          s.tipoProducto == 'Fresca' ? 'F' : 'C',
          style: TextStyle(
            color: sinStock ? Colors.grey : cs.onPrimaryContainer,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      title: Text('${s.nombreCategoria} — ${s.tipoProducto}'),
      subtitle: Text(
        '${s.stockVendible.toStringAsFixed(1)} ${s.unidadMedida} disp.',
      ),
      trailing: sinStock
          ? const Text(
              'Sin stock',
              style: TextStyle(color: Colors.red, fontSize: 12),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (enCarrito > 0)
                  Text(
                    '$enCarrito  ',
                    style: TextStyle(
                      color: cs.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                FilledButton.tonal(
                  onPressed: () => _agregarItem(s.idProducto),
                  child: const Icon(Icons.add, size: 18),
                ),
              ],
            ),
    );
  }

  Widget _buildPagoPanel(ColorScheme cs, VentaProvider ventProv) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        border: Border(top: BorderSide(color: cs.outlineVariant)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // IVA y Descuento
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ivaCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'IVA (\$)',
                    border: OutlineInputBorder(),
                    prefixText: '\$ ',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _descCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Descuento (\$)',
                    border: OutlineInputBorder(),
                    prefixText: '\$ ',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Resumen
          if (_carrito.isNotEmpty) ...[
            _resumenFila('Subtotal', _subtotal, cs),
            if (_descVal > 0)
              _resumenFila('Descuento', -_descVal, cs, color: Colors.orange),
            if (_ivaVal > 0)
              _resumenFila('IVA', _ivaVal, cs, color: Colors.blue),
            const Divider(height: 8),
            _resumenFila(
              'Total a pagar',
              _total,
              cs,
              bold: true,
              fontSize: 18,
              color: cs.primary,
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _montoCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Monto recibido',
                    prefixIcon: Icon(Icons.attach_money),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              DropdownButton<String>(
                value: _metodoPago,
                items: const [
                  DropdownMenuItem(value: 'Efectivo', child: Text('Efectivo')),
                  DropdownMenuItem(
                    value: 'Transferencia',
                    child: Text('Transf.'),
                  ),
                ],
                onChanged: (v) => setState(() => _metodoPago = v!),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: ventProv.loading ? null : _registrarVenta,
              icon: ventProv.loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.receipt_long),
              label: const Text('Registrar venta'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resumenFila(
    String label,
    double valor,
    ColorScheme cs, {
    bool bold = false,
    double fontSize = 13,
    Color? color,
  }) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(
        label,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.bold : null,
        ),
      ),
      Text(
        '\$${valor.abs().toStringAsFixed(0)}',
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.bold : null,
          color: color,
        ),
      ),
    ],
  );
}

// ─────────────────────────────────────────────────────────────
// Tab 2: Historial de ventas con maestro-detalle
// ─────────────────────────────────────────────────────────────
class _HistorialTab extends StatefulWidget {
  final bool canAnular;
  final bool canEdit;
  const _HistorialTab({
    required this.canAnular,
    required this.canEdit,
  });

  @override
  State<_HistorialTab> createState() => _HistorialTabState();
}

class _HistorialTabState extends State<_HistorialTab> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<VentaProvider>();
    final cs = Theme.of(context).colorScheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(10),
          child: TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: 'Buscar por documento o cliente…',
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchCtrl.clear();
                        context.read<VentaProvider>().cargar();
                      },
                    )
                  : null,
            ),
            onChanged: (v) => context.read<VentaProvider>().cargar(busqueda: v),
          ),
        ),
        Expanded(
          child: prov.loading
              ? const Center(child: CircularProgressIndicator())
              : prov.ventas.isEmpty
              ? const Center(child: Text('Sin ventas registradas'))
              : ListView.builder(
                  itemCount: prov.ventas.length,
                  itemBuilder: (_, i) => _VentaTile(
                    venta: prov.ventas[i],
                    canAnular: widget.canAnular,
                    canEdit: widget.canEdit,
                    cs: cs,
                  ),
                ),
        ),
      ],
    );
  }
}

class _VentaTile extends StatelessWidget {
  final VentaEntity venta;
  final bool canAnular;
  final bool canEdit;
  final ColorScheme cs;
  const _VentaTile({
    required this.venta,
    required this.canAnular,
    required this.canEdit,
    required this.cs,
  });

  @override
  Widget build(BuildContext context) {
    final anulada = !venta.estado;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CircleAvatar(
              backgroundColor:
                  anulada ? cs.errorContainer : cs.primaryContainer,
              child: Text(
                '#${venta.idVenta}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color:
                      anulada ? cs.onErrorContainer : cs.onPrimaryContainer,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    venta.nombreCliente,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      decoration:
                          anulada ? TextDecoration.lineThrough : null,
                      color: anulada ? Colors.grey : null,
                    ),
                  ),
                  Text(
                    '${venta.tipoVenta} · ${venta.fechaVenta.toLocal().toString().substring(0, 16)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                  Text(
                    '\$${venta.totalPagar.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    anulada ? 'Anulada' : 'Activa',
                    style: TextStyle(
                      fontSize: 11,
                      color: anulada ? cs.error : Colors.green,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 108,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    constraints: const BoxConstraints(
                      minWidth: 36,
                      minHeight: 36,
                    ),
                    padding: EdgeInsets.zero,
                    icon: const Icon(
                      Icons.visibility,
                      color: Colors.blue,
                      size: 20,
                    ),
                    tooltip: 'Ver detalle',
                    onPressed: () => _verDetalle(context),
                  ),
                  if (venta.estado && (canAnular || canEdit))
                    IconButton(
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: Colors.orange,
                        size: 20,
                      ),
                      tooltip: 'Editar / Anular',
                      onPressed: () => _verDetalle(context),
                    ),
                  if (!venta.estado)
                    IconButton(
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.delete,
                        color: Colors.red,
                        size: 20,
                      ),
                      tooltip: 'Eliminar',
                      onPressed: () => _confirmarEliminar(context),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _verDetalle(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _DetalleVentaSheet(venta: venta, canAnular: canAnular),
    );
  }

  Future<void> _confirmarEliminar(BuildContext context) async {
    final confirma = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar venta'),
        content: Text('¿Eliminar definitivamente la venta #${venta.idVenta}?'),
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
    if (confirma != true || !context.mounted) return;
    final prov = context.read<VentaProvider>();
    final ok = await prov.eliminar(venta.idVenta);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? 'Venta eliminada.' : prov.error ?? 'Error al eliminar.',
        ),
        backgroundColor: ok ? null : Theme.of(context).colorScheme.error,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Modal maestro-detalle de una venta
// ─────────────────────────────────────────────────────────────
class _DetalleVentaSheet extends StatefulWidget {
  final VentaEntity venta;
  final bool canAnular;
  const _DetalleVentaSheet({required this.venta, required this.canAnular});

  @override
  State<_DetalleVentaSheet> createState() => _DetalleVentaSheetState();
}

class _DetalleVentaSheetState extends State<_DetalleVentaSheet> {
  VentaEntity? _ventaCompleta;
  bool _loading = true;
  final _motivoCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cargarDetalle();
  }

  @override
  void dispose() {
    _motivoCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarDetalle() async {
    try {
      final v = await context.read<VentaProvider>().repository.detalle(
        widget.venta.idVenta,
      );
      if (mounted) {
        setState(() {
          _ventaCompleta = v;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _anular() async {
    if (_motivoCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingrese el motivo de anulación.')),
      );
      return;
    }
    final ok = await context.read<VentaProvider>().anular(
      widget.venta.idVenta,
      _motivoCtrl.text.trim(),
    );
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? 'Venta anulada' : context.read<VentaProvider>().error ?? 'Error',
        ),
        backgroundColor: ok ? null : Theme.of(context).colorScheme.error,
      ),
    );
    // Recargar lista
    context.read<VentaProvider>().cargar();
  }

  @override
  Widget build(BuildContext context) {
    final v = _ventaCompleta ?? widget.venta;
    final cs = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (_, scroll) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                controller: scroll,
                children: [
                  // Handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: cs.outlineVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ── Cabecera ──
                  Text(
                    'Venta #${v.idVenta}',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text('${v.nombreCliente} · ${v.tipoVenta}'),
                  Text(
                    v.fechaVenta.toLocal().toString().substring(0, 16),
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  if (!v.estado) ...[
                    const SizedBox(height: 4),
                    Chip(
                      label: const Text('ANULADA'),
                      backgroundColor: cs.errorContainer,
                      labelStyle: TextStyle(color: cs.onErrorContainer),
                    ),
                    if (v.motivoAnulacion != null)
                      Text(
                        'Motivo: ${v.motivoAnulacion}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                  ],

                  const Divider(height: 24),

                  // ── Detalle de ítems ──
                  if (v.detalle.isEmpty)
                    const Text('Sin detalle disponible.')
                  else ...[
                    Text(
                      'Productos',
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ...v.detalle.map(
                      (d) => Card(
                        child: ListTile(
                          dense: true,
                          title: Text(
                            '${d.nombreCategoria} — ${d.presentacion}',
                          ),
                          subtitle: Text('Lote: ${d.numeroLote}'),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${d.cantidad.toStringAsFixed(1)} ${d.unidadMedida}',
                              ),
                              Text(
                                '\$${d.precioUnitario.toStringAsFixed(0)} / u',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey,
                                ),
                              ),
                              Text(
                                '\$${(d.cantidad * d.precioUnitario).toStringAsFixed(0)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],

                  const Divider(height: 24),

                  // ── Resumen financiero ──
                  Text(
                    'Resumen',
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  _filaDato('IVA', '\$${v.iva.toStringAsFixed(0)}'),
                  _filaDato(
                    'Descuento',
                    '\$${v.descuentoTotal.toStringAsFixed(0)}',
                  ),
                  const Divider(height: 8),
                  _filaDato(
                    'Total pagado',
                    '\$${v.totalPagar.toStringAsFixed(0)}',
                    bold: true,
                    color: cs.primary,
                  ),

                  // ── Pagos ──
                  if (v.pagos.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ...v.pagos.map(
                      (p) => ListTile(
                        dense: true,
                        leading: Icon(
                          p.metodo == 'Efectivo'
                              ? Icons.money
                              : Icons.account_balance,
                          color: cs.primary,
                        ),
                        title: Text(p.metodo),
                        trailing: Text(
                          '\$${p.montoRecibido.toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: p.referencia != null
                            ? Text(p.referencia!)
                            : null,
                      ),
                    ),
                  ],

                  // ── Anulación ──
                  if (v.estado && canAnular) ...[
                    const Divider(height: 24),
                    Text(
                      'Anular venta',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: cs.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _motivoCtrl,
                      decoration: InputDecoration(
                        labelText: 'Motivo de anulación',
                        border: const OutlineInputBorder(),
                        filled: true,
                        fillColor: cs.errorContainer.withAlpha(60),
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.cancel_outlined),
                        label: const Text('Confirmar anulación'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: cs.error,
                          side: BorderSide(color: cs.error),
                        ),
                        onPressed: _anular,
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cerrar'),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  bool get canAnular => widget.canAnular;

  Widget _filaDato(
    String label,
    String valor, {
    bool bold = false,
    Color? color,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontWeight: bold ? FontWeight.bold : null),
        ),
        Text(
          valor,
          style: TextStyle(
            fontWeight: bold ? FontWeight.bold : null,
            color: color,
          ),
        ),
      ],
    ),
  );
}
