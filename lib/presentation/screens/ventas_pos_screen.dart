import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/venta_entity.dart';
import '../providers/venta_provider.dart';
import '../providers/producto_provider.dart';
import '../providers/cliente_provider.dart';

/// Pantalla de punto de venta (POS).
/// El cajero selecciona cliente, agrega ítems y registra el pago.
/// El FEFO es invisible: el backend elige el lote automáticamente.
class VentasPosScreen extends StatefulWidget {
  const VentasPosScreen({super.key});

  @override
  State<VentasPosScreen> createState() => _VentasPosScreenState();
}

class _VentasPosScreenState extends State<VentasPosScreen> {
  final _docCtrl = TextEditingController();
  final _montoCtrl = TextEditingController();
  String _tipoVenta = 'Detal';
  String _metodoPago = 'Efectivo';

  // Carrito: id_producto -> cantidad
  final Map<int, double> _carrito = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductoProvider>()
        ..cargarProductos()
        ..cargarStock();
      context.read<ClienteProvider>().cargar();
    });
  }

  @override
  void dispose() {
    _docCtrl.dispose();
    _montoCtrl.dispose();
    super.dispose();
  }

  void _agregarItem(int idProducto) {
    final stock = context.read<ProductoProvider>().stockList;
    final itemStock = stock.where((s) => s.idProducto == idProducto).firstOrNull;
    final nuevaCantidad = (_carrito[idProducto] ?? 0) + 1;
    if (itemStock == null || nuevaCantidad > itemStock.stockVendible) {
      final nombre = itemStock != null
          ? '${itemStock.nombreCategoria} ${itemStock.tipoProducto}'
          : 'el producto';
      final disp = itemStock != null
          ? '${itemStock.stockVendible.toStringAsFixed(1)} ${itemStock.unidadMedida}'
          : '0';
      _snack('Stock insuficiente para $nombre (disponible: $disp)', error: true);
      return;
    }
    setState(() {
      _carrito[idProducto] = nuevaCantidad;
    });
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
    final prodProv = context.read<ProductoProvider>();
    final ventProv = context.read<VentaProvider>();
    final errStock = ventProv.validarStockCarrito(_carrito, prodProv.stockList);
    if (errStock != null) {
      _snack(errStock, error: true);
      return;
    }
    final monto = double.tryParse(_montoCtrl.text.trim()) ?? 0;
    if (monto <= 0) {
      _snack('Ingrese el monto recibido', error: true);
      return;
    }
    final totalEstimado = ventProv.calcularTotal(
      _carrito,
      prodProv.productos,
      _tipoVenta,
    );
    if (totalEstimado > 0 && monto < totalEstimado) {
      _snack(
        'Monto recibido insuficiente (total: \$${totalEstimado.toStringAsFixed(0)})',
        error: true,
      );
      return;
    }

    final items = _carrito.entries
        .map((e) => ItemVentaEntity(idProducto: e.key, cantidad: e.value))
        .toList();
    final pagos = [PagoVentaEntity(metodo: _metodoPago, montoRecibido: monto)];

    final ok = await context.read<VentaProvider>().crear(
      numeroDocumento: _docCtrl.text.trim(),
      tipoVenta: _tipoVenta,
      items: items,
      pagos: pagos,
    );

    if (!mounted) return;
    if (ok) {
      setState(() {
        _carrito.clear();
        _montoCtrl.clear();
      });
      final venta = context.read<VentaProvider>().ventaActual;
      _snack(
        'Venta registrada — Total: \$${venta?.totalPagar.toStringAsFixed(0)}',
      );
      context.read<ProductoProvider>().cargarStock();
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
    final totalEstimado = ventProv.calcularTotal(
      _carrito,
      prodProv.productos,
      _tipoVenta,
    );
    final cs = Theme.of(context).colorScheme;

    return Column(
      children: [
        // ── Cabecera de la venta ──
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _docCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Documento cliente',
                    prefixIcon: Icon(Icons.person_search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              DropdownButton<String>(
                value: _tipoVenta,
                items: const [
                  DropdownMenuItem(value: 'Detal', child: Text('Detal')),
                  DropdownMenuItem(
                    value: 'Mayorista',
                    child: Text('Mayorista'),
                  ),
                ],
                onChanged: (v) => setState(() => _tipoVenta = v!),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // ── Carrito ──
        if (_carrito.isNotEmpty) ...[
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: _carrito.entries.map((entry) {
                final prod = stock
                    .where((s) => s.idProducto == entry.key)
                    .firstOrNull;
                return ListTile(
                  dense: true,
                  title: Text(
                    prod != null
                        ? '${prod.nombreCategoria} ${prod.tipoProducto}'
                        : 'Producto ${entry.key}',
                  ),
                  subtitle: Text(prod?.unidadMedida ?? ''),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline, size: 20),
                        onPressed: () => _quitarItem(entry.key),
                      ),
                      Text(
                        entry.value.toStringAsFixed(
                          entry.value % 1 == 0 ? 0 : 1,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline, size: 20),
                        onPressed: () => _agregarItem(entry.key),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
        ],

        // ── Lista de productos con stock ──
        Expanded(
          child: prodProv.loading
              ? const Center(child: CircularProgressIndicator())
              : stock.isEmpty
              ? const Center(child: Text('Sin stock disponible'))
              : ListView.builder(
                  itemCount: stock.length,
                  itemBuilder: (_, i) {
                    final s = stock[i];
                    final enCarrito = _carrito[s.idProducto] ?? 0;
                    final sinStock = s.stockVendible <= 0;
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: sinStock
                            ? Colors.grey.shade300
                            : cs.primaryContainer,
                        child: Text(
                          s.tipoProducto == 'Fresca' ? 'F' : 'C',
                          style: TextStyle(
                            color: sinStock
                                ? Colors.grey
                                : cs.onPrimaryContainer,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text('${s.nombreCategoria} — ${s.tipoProducto}'),
                      subtitle: Text(
                        '${s.stockVendible.toStringAsFixed(1)} ${s.unidadMedida} disponibles',
                      ),
                      trailing: sinStock
                          ? const Text(
                              'Sin stock',
                              style: TextStyle(color: Colors.red),
                            )
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (enCarrito > 0)
                                  Text(
                                    '$enCarrito en carrito  ',
                                    style: TextStyle(
                                      color: cs.primary,
                                      fontSize: 12,
                                    ),
                                  ),
                                FilledButton.tonal(
                                  onPressed: () => _agregarItem(s.idProducto),
                                  child: const Icon(Icons.add, size: 18),
                                ),
                              ],
                            ),
                    );
                  },
                ),
        ),

        // ── Pago ──
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            border: Border(top: BorderSide(color: cs.outlineVariant)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_carrito.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total estimado',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '\$${totalEstimado.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: cs.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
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
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  DropdownButton<String>(
                    value: _metodoPago,
                    items: const [
                      DropdownMenuItem(
                        value: 'Efectivo',
                        child: Text('Efectivo'),
                      ),
                      DropdownMenuItem(
                        value: 'Transferencia',
                        child: Text('Transferencia'),
                      ),
                    ],
                    onChanged: (v) => setState(() => _metodoPago = v!),
                  ),
                ],
              ),
              const SizedBox(height: 12),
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
        ),
      ],
    );
  }
}
