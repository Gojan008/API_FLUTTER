// ignore_for_file: use_build_context_synchronously
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../domain/entities/venta_entity.dart';
import '../../domain/entities/producto_entity.dart';
import '../providers/venta_provider.dart';
import '../providers/producto_provider.dart';
import '../providers/cliente_provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/widgets.dart';

ThemeData _ventasTheme(BuildContext context) {
  final theme = Theme.of(context);
  final isDark = theme.brightness == Brightness.dark;
  final primary = ForesasModuleColors.ventasPrimary(isDark);
  final secondary = ForesasModuleColors.ventasSecondary(isDark);
  final soft = ForesasModuleColors.ventasSoft(isDark);
  final onPrimary = isDark ? ForesasColors.fondoOscuro : ForesasColors.blanco;
  final scheme = theme.colorScheme.copyWith(
    primary: primary,
    onPrimary: onPrimary,
    primaryContainer: soft,
    onPrimaryContainer: isDark
        ? ForesasColors.textoPrincipalOscuro
        : const Color(0xFF672B35),
    secondary: secondary,
    onSecondary: isDark
        ? ForesasColors.fondoOscuro
        : ForesasColors.textoPrincipal,
    tertiary: secondary,
    onTertiary: isDark
        ? ForesasColors.fondoOscuro
        : ForesasColors.textoPrincipal,
    tertiaryContainer: soft,
    error: ForesasModuleColors.cancelada(isDark),
    errorContainer: isDark
        ? const Color(0xFF4A2D34)
        : ForesasModuleColors.ventasFondoApoyo,
  );
  return theme.copyWith(
    colorScheme: scheme,
    filledButtonTheme: FilledButtonThemeData(
      style: theme.filledButtonTheme.style?.copyWith(
        backgroundColor: WidgetStatePropertyAll(primary),
        foregroundColor: WidgetStatePropertyAll(onPrimary),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: theme.outlinedButtonTheme.style?.copyWith(
        foregroundColor: WidgetStatePropertyAll(primary),
        side: WidgetStatePropertyAll<BorderSide?>(BorderSide(color: primary)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: theme.textButtonTheme.style?.copyWith(
        foregroundColor: WidgetStatePropertyAll(primary),
      ),
    ),
  );
}

// ════════════════════════════════════════════════════════════
// Pantalla de Ventas (POS · Historial)
// ════════════════════════════════════════════════════════════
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
    // Al cambiar al POS (tab 1) recarga stock para ver lotes producidos recién
    _tab.addListener(() {
      if (_tab.index == 1 && mounted) {
        context.read<ProductoProvider>().cargarStock();
      }
    });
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
    final canRegistrar = auth.puede('Ventas', 'Registrar');
    final canAnular = auth.puede('Ventas', 'Anular');
    final canEditar = auth.puede('Ventas', 'Editar');
    final theme = _ventasTheme(context);
    final cs = theme.colorScheme;

    return Theme(
      data: theme,
      child: Column(
        children: [
          TabBar(
            controller: _tab,
            indicatorColor: cs.primary,
            labelColor: cs.primary,
            unselectedLabelColor: cs.onSurfaceVariant,
            tabs: const [
              Tab(icon: Icon(Icons.list_alt_outlined), text: 'Historial'),
              Tab(
                icon: Icon(Icons.add_shopping_cart_outlined),
                text: 'Registrar',
              ),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _HistorialTab(canAnular: canAnular, canEditar: canEditar),
                canRegistrar
                    ? const _PosTab()
                    : const FoEmptyState(
                        icon: Icons.lock_outline,
                        title: 'Sin permiso',
                        subtitle: 'No tienes permiso para registrar ventas.',
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// POS — Registrar venta
class _PosTab extends StatefulWidget {
  const _PosTab();

  @override
  State<_PosTab> createState() => _PosTabState();
}

class _OrdenItem {
  final StockProductoEntity stock;
  final ProductoEntity producto;
  final LoteDisponibleEntity lote;
  double cantidad;

  _OrdenItem({
    required this.stock,
    required this.producto,
    required this.lote,
    required this.cantidad,
  });
}

class _PosTabState extends State<_PosTab> {
  static const _documentoGeneral = '222222222222';

  String _numeroDocumentoCliente = _documentoGeneral;
  final _descCtrl = TextEditingController(text: '0');
  final _montoCtrl = TextEditingController();
  final Map<int, TextEditingController> _cantidadCtrls = {};
  final Map<int, Future<List<LoteDisponibleEntity>>> _lotesFutures = {};
  String _tipoVenta = 'Detal';
  String _metodoPago = 'Efectivo';
  bool _aplicarIva = false;
  DateTime _fechaVenta = DateTime.now();

  // Carrito indexado por lote para mantener independiente la disponibilidad real.
  final Map<int, _OrdenItem> _carrito = {};

  @override
  void dispose() {
    _descCtrl.dispose();
    _montoCtrl.dispose();
    for (final controller in _cantidadCtrls.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String _cantidadTexto(double cantidad) => cantidad % 1 == 0
      ? cantidad.toStringAsFixed(0)
      : cantidad.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');

  TextEditingController _controlCantidad(_OrdenItem item) =>
      _cantidadCtrls.putIfAbsent(
        item.lote.idLote,
        () => TextEditingController(text: _cantidadTexto(item.cantidad)),
      );

  double get _subtotal {
    double t = 0;
    for (final item in _carrito.values) {
      t +=
          item.cantidad *
          (_tipoVenta == 'Mayorista'
              ? item.producto.precioVentaMayorista
              : item.producto.precioVentaDetal);
    }
    return t;
  }

  double get _descVal => double.tryParse(_descCtrl.text) ?? 0;
  double get _ivaVal => _aplicarIva ? ((_subtotal - _descVal) * 0.19) : 0;
  double get _total => _subtotal - _descVal + _ivaVal;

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

  Future<List<LoteDisponibleEntity>> _lotesDe(
    int idProducto,
    VentaProvider ventaProvider,
  ) => _lotesFutures.putIfAbsent(
    idProducto,
    () => ventaProvider.repository.listarLotes(idProducto),
  );

  void _agregarLote(
    StockProductoEntity stock,
    ProductoEntity producto,
    LoteDisponibleEntity lote, {
    bool todoElStock = false,
  }) {
    if (!producto.estado ||
        stock.stockVendible <= 0 ||
        lote.cantidadDisponible <= 0) {
      _snack('No hay stock real disponible para agregar.', error: true);
      return;
    }

    final actual = _carrito[lote.idLote];
    final siguiente = todoElStock
        ? lote.cantidadDisponible
        : (actual?.cantidad ?? 0) + 1;
    final cantidad = siguiente.clamp(0, lote.cantidadDisponible).toDouble();
    if (cantidad <= 0) return;

    setState(() {
      if (actual == null) {
        _carrito[lote.idLote] = _OrdenItem(
          stock: stock,
          producto: producto,
          lote: lote,
          cantidad: cantidad,
        );
      } else {
        actual.cantidad = cantidad;
      }
      _controlCantidad(_carrito[lote.idLote]!).text = _cantidadTexto(cantidad);
    });
  }

  void _cambiarCantidad(int idLote, double cantidad) {
    final item = _carrito[idLote];
    if (item == null) return;
    final ajustada = cantidad.clamp(0, item.lote.cantidadDisponible).toDouble();
    if (ajustada <= 0) {
      _cantidadCtrls.remove(idLote)?.dispose();
      setState(() => _carrito.remove(idLote));
      return;
    }
    setState(() {
      item.cantidad = ajustada;
      _controlCantidad(item).value = TextEditingValue(
        text: _cantidadTexto(ajustada),
        selection: TextSelection.collapsed(
          offset: _cantidadTexto(ajustada).length,
        ),
      );
    });
  }

  void _editarCantidad(int idLote, String valor) {
    final item = _carrito[idLote];
    if (item == null) return;
    final cantidad = double.tryParse(valor.replaceAll(',', '.'));
    if (valor.trim().isEmpty) {
      setState(() => item.cantidad = 0);
    } else if (cantidad != null && cantidad >= 0) {
      setState(() => item.cantidad = cantidad);
    }
  }

  Future<void> _actualizarStock() async {
    await context.read<ProductoProvider>().cargarStock();
    if (!mounted) return;
    setState(_lotesFutures.clear);
  }

  // ── Registrar ──
  Future<void> _registrarVenta() async {
    if (_carrito.isEmpty) {
      _snack('Agregue al menos un producto', error: true);
      return;
    }
    if (_carrito.values.any(
      (item) =>
          item.cantidad <= 0 || item.cantidad > item.lote.cantidadDisponible,
    )) {
      _snack('Revise las cantidades de la orden.', error: true);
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

    final items = _carrito.values
        .map(
          (item) => ItemVentaEntity(
            idProducto: item.producto.idProducto,
            cantidad: item.cantidad,
            idLote: item.lote.idLote,
          ),
        )
        .toList();
    final pagos = [PagoVentaEntity(metodo: _metodoPago, montoRecibido: monto)];

    final ok = await context.read<VentaProvider>().crear(
      numeroDocumento: _numeroDocumentoCliente,
      tipoVenta: _tipoVenta,
      items: items,
      pagos: pagos,
      iva: double.parse(_ivaVal.toStringAsFixed(2)),
      descuentoTotal: _descVal,
      fechaVenta: _fechaVenta,
    );
    if (!mounted) return;
    if (ok) {
      final v = context.read<VentaProvider>().ventaActual;
      setState(() {
        for (final controller in _cantidadCtrls.values) {
          controller.dispose();
        }
        _cantidadCtrls.clear();
        _carrito.clear();
        _montoCtrl.clear();
        _descCtrl.text = '0';
        _aplicarIva = false;
      });
      await context.read<ProductoProvider>().cargarStock();
      if (!mounted) return;
      setState(_lotesFutures.clear);
      _snack(
        'Venta #${v?.idVenta} registrada — \$${v?.totalPagar.toStringAsFixed(0)}',
      );
    } else {
      _snack(
        context.read<VentaProvider>().error ?? 'Error al registrar',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ventProv = context.watch<VentaProvider>();
    final prodProv = context.watch<ProductoProvider>();
    final clientes = context.watch<ClienteProvider>();
    final cs = Theme.of(context).colorScheme;

    return Column(
      children: [
        Expanded(
          child: Column(
            children: [
              Container(
                color: cs.surfaceContainerLow,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _selectorCliente(clientes)),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 160,
                          child: DropdownButtonFormField<String>(
                            key: const ValueKey('pos-type-dropdown'),
                            initialValue: _tipoVenta,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Tipo',
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 16,
                              ),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'Detal',
                                child: Text(
                                  'Detal',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              DropdownMenuItem(
                                value: 'Mayorista',
                                child: Text(
                                  'Mayorista',
                                  overflow: TextOverflow.ellipsis,
                                ),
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
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _seleccionarFecha,
                        icon: const Icon(
                          Icons.calendar_today_outlined,
                          size: 17,
                        ),
                        label: Text(
                          'Fecha: ${_fechaVenta.toLocal().toString().substring(0, 16)}',
                          style: const TextStyle(fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Theme.of(context)
                              .colorScheme
                              .primary,
                          side: BorderSide(
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          minimumSize: const Size.fromHeight(38),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 760) {
                      return Row(
                        children: [
                          Expanded(
                            flex: 6,
                            child: _buildCatalogo(prodProv, ventProv),
                          ),
                          VerticalDivider(width: 1, color: cs.outlineVariant),
                          Expanded(flex: 5, child: _buildOrden(ventProv)),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        Expanded(
                          flex: 5,
                          child: _buildCatalogo(prodProv, ventProv),
                        ),
                        Divider(height: 1, color: cs.outlineVariant),
                        Expanded(flex: 5, child: _buildOrden(ventProv)),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _selectorCliente(ClienteProvider clientesProvider) {
    final clientes = clientesProvider.clientes
        .where(
          (cliente) =>
              cliente.estado && cliente.numeroDocumento != _documentoGeneral,
        )
        .toList();
    final opciones = [
      const DropdownMenuItem(
        value: _documentoGeneral,
        child: Text('Cliente General / Final', overflow: TextOverflow.ellipsis),
      ),
      ...clientes.map(
        (cliente) => DropdownMenuItem(
          value: cliente.numeroDocumento,
          child: Text(
            '${cliente.nombreCliente} · ${cliente.numeroDocumento}',
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    ];
    final selected =
        opciones.any((option) => option.value == _numeroDocumentoCliente)
        ? _numeroDocumentoCliente
        : _documentoGeneral;

    return DropdownButtonFormField<String>(
      key: const ValueKey('pos-client-dropdown'),
      initialValue: selected,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'A quién se le vende',
        prefixIcon: Icon(Icons.person_search),
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 16),
      ),
      items: opciones,
      onChanged: (value) {
        if (value != null) {
          setState(() => _numeroDocumentoCliente = value);
        }
      },
    );
  }

  Future<void> _seleccionarFecha() async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: _fechaVenta,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (fecha == null || !mounted) return;
    final hora = await showTimePicker(
      context: context,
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
  }

  Widget _buildCatalogo(
    ProductoProvider productoProvider,
    VentaProvider ventaProvider,
  ) {
    final productosPorId = {
      for (final producto in productoProvider.productos)
        producto.idProducto: producto,
    };
    final catalogo = productoProvider.stockList
        .where((stock) => productosPorId[stock.idProducto]?.estado != false)
        .toList();

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: [
              Icon(
                Icons.inventory_2_outlined,
                size: 18,
                color: Theme.of(context).colorScheme.primary,
              ),
              SizedBox(width: 6),
              Text(
                'Catálogo de fresas',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _actualizarStock,
            child: productoProvider.loading && catalogo.isEmpty
                ? ListView(
                    physics: AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: 150,
                        child: Center(child: FoLoadingState()),
                      ),
                    ],
                  )
                : catalogo.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: 150,
                        child: FoEmptyState(
                          icon: Icons.inventory_2_outlined,
                          title: 'Catálogo vacío',
                          subtitle:
                              productoProvider.error ??
                              'No hay productos activos para mostrar.',
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
                    itemCount: catalogo.length,
                    itemBuilder: (context, index) {
                      final stock = catalogo[index];
                      final producto = productosPorId[stock.idProducto];
                      return _ProductoLotesCard(
                        stock: stock,
                        producto: producto,
                        lotes: _lotesDe(stock.idProducto, ventaProvider),
                        cantidadEnOrden: _carrito.values
                            .where(
                              (item) =>
                                  item.stock.idProducto == stock.idProducto,
                            )
                            .fold<double>(
                              0,
                              (total, item) => total + item.cantidad,
                            ),
                        onAgregar:
                            producto == null ||
                                !producto.estado ||
                                stock.stockVendible <= 0
                            ? null
                            : (lote, todoElStock) => _agregarLote(
                                stock,
                                producto,
                                lote,
                                todoElStock: todoElStock,
                              ),
                        onReintentar: () {
                          setState(
                            () => _lotesFutures.remove(stock.idProducto),
                          );
                        },
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildOrden(VentaProvider ventaProvider) {
    final items = _carrito.values.toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: [
              Icon(
                Icons.shopping_cart_outlined,
                size: 18,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Orden activa',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                '${items.length} ${items.length == 1 ? 'ítem' : 'ítems'}',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            children: [
              if (items.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Añade uno o varios lotes desde el catálogo.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ),
              ...items.map(
                (item) => _OrdenItemCard(
                  item: item,
                  tipoVenta: _tipoVenta,
                  cantidadController: _controlCantidad(item),
                  onChanged: (value) =>
                      _editarCantidad(item.lote.idLote, value),
                  onEditingComplete: () =>
                      _cambiarCantidad(item.lote.idLote, item.cantidad),
                  onMenos: () =>
                      _cambiarCantidad(item.lote.idLote, item.cantidad - 1),
                  onMas: () =>
                      _cambiarCantidad(item.lote.idLote, item.cantidad + 1),
                  onTodoElStock: () => _cambiarCantidad(
                    item.lote.idLote,
                    item.lote.cantidadDisponible,
                  ),
                ),
              ),
              const Divider(height: 18),
              _buildPagoPanel(ventaProvider),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPagoPanel(VentaProvider ventaProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Pago',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(height: 8),
        if (_carrito.isNotEmpty) ...[
          _fila('Subtotal', _subtotal),
          if (_descVal > 0)
            _fila(
              'Descuento',
              -_descVal,
              color: Theme.of(context).colorScheme.tertiary,
            ),
          if (_ivaVal > 0)
            _fila(
              'IVA (19%)',
              _ivaVal,
              color: Theme.of(context).colorScheme.secondary,
            ),
          const Divider(height: 12),
          _fila(
            'Total a pagar',
            _total,
            bold: true,
            fontSize: 16,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 8),
        ],
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text(
            _aplicarIva
                ? 'Aplicar IVA (19%) · \$${_ivaVal.toStringAsFixed(0)}'
                : 'Sin IVA',
            style: const TextStyle(fontSize: 13),
          ),
          value: _aplicarIva,
          activeThumbColor: Theme.of(context).colorScheme.primary,
          onChanged: (value) => setState(() => _aplicarIva = value),
        ),
        FoTextField(
          controller: _descCtrl,
          label: 'Descuento (\$)',
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        FoTextField(
          controller: _montoCtrl,
          label: 'Monto recibido',
          prefixIcon: Icons.attach_money,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _metodoPago,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Método de pago',
            isDense: true,
          ),
          items: const [
            DropdownMenuItem(value: 'Efectivo', child: Text('Efectivo')),
            DropdownMenuItem(
              value: 'Transferencia',
              child: Text('Transferencia'),
            ),
          ],
          onChanged: (value) {
            if (value != null) setState(() => _metodoPago = value);
          },
        ),
        const SizedBox(height: 10),
        FoFilledButton(
          label: 'Registrar venta',
          icon: Icons.receipt_long,
          loading: ventaProvider.loading,
          backgroundColor: Theme.of(context).colorScheme.primary,
          onPressed: _registrarVenta,
        ),
      ],
    );
  }

  Widget _fila(
    String label,
    double valor, {
    bool bold = false,
    double fontSize = 13,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: bold ? FontWeight.w700 : null,
            ),
          ),
          Text(
            '\$${valor.abs().toStringAsFixed(0)}',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: bold ? FontWeight.w700 : null,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

typedef _AgregarLote = void Function(
  LoteDisponibleEntity lote,
  bool todoElStock,
);

class _ProductoLotesCard extends StatelessWidget {
  final StockProductoEntity stock;
  final ProductoEntity? producto;
  final Future<List<LoteDisponibleEntity>> lotes;
  final double cantidadEnOrden;
  final _AgregarLote? onAgregar;
  final VoidCallback onReintentar;

  const _ProductoLotesCard({
    required this.stock,
    required this.producto,
    required this.lotes,
    required this.cantidadEnOrden,
    required this.onAgregar,
    required this.onReintentar,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    stock.tipoProducto == 'Fresca'
                        ? Icons.eco_outlined
                        : Icons.ac_unit,
                    size: 18,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${stock.nombreCategoria} · ${stock.tipoProducto} · '
                        '${stock.presentacion}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        stock.stockVendible > 0
                            ? '${stock.stockVendible.toStringAsFixed(1)} '
                                  '${stock.unidadMedida} disponibles'
                            : 'Sin stock disponible'
                                  '${cantidadEnOrden > 0 ? ' · En orden: ${cantidadEnOrden.toStringAsFixed(1)}' : ''}',
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 14),
            FutureBuilder<List<LoteDisponibleEntity>>(
              future: lotes,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: LinearProgressIndicator(minHeight: 2),
                  );
                }
                if (snapshot.hasError) {
                  return Row(
                    children: [
                      Expanded(
                        child: Text(
                          'No se pudieron cargar los lotes.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.tertiary,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: onReintentar,
                        child: const Text('Reintentar'),
                      ),
                    ],
                  );
                }
                final disponibles = (snapshot.data ?? const [])
                    .where((lote) => lote.cantidadDisponible > 0)
                    .toList();
                if (disponibles.isEmpty) {
                  return Text(
                    'No hay lotes reales con stock disponible para venta.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  );
                }
                return Column(
                  children: disponibles.map((lote) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Lote ${lote.numeroLote} · '
                            '${lote.cantidadDisponible.toStringAsFixed(1)} '
                            '${stock.unidadMedida} · vence '
                            '${lote.fechaVencimiento.toLocal().toString().substring(0, 10)}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11),
                          ),
                          if (lote.nombreUbicacion.isNotEmpty)
                            Text(
                              lote.nombreUbicacion,
                              style: TextStyle(
                                fontSize: 10,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                          if (onAgregar != null)
                            Wrap(
                              alignment: WrapAlignment.end,
                              spacing: 4,
                              children: [
                                TextButton(
                                  onPressed: () => onAgregar!(lote, true),
                                  child: const Text('Todo el stock'),
                                ),
                                IconButton.filledTonal(
                                  tooltip: 'Agregar lote',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => onAgregar!(lote, false),
                                  icon: const Icon(Icons.add, size: 18),
                                ),
                              ],
                            )
                          else
                            Text(
                              'Cargando precio del producto…',
                              style: TextStyle(
                                fontSize: 11,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _OrdenItemCard extends StatelessWidget {
  final _OrdenItem item;
  final String tipoVenta;
  final TextEditingController cantidadController;
  final ValueChanged<String> onChanged;
  final VoidCallback onEditingComplete;
  final VoidCallback onMenos;
  final VoidCallback onMas;
  final VoidCallback onTodoElStock;

  const _OrdenItemCard({
    required this.item,
    required this.tipoVenta,
    required this.cantidadController,
    required this.onChanged,
    required this.onEditingComplete,
    required this.onMenos,
    required this.onMas,
    required this.onTodoElStock,
  });

  @override
  Widget build(BuildContext context) {
    final precio = tipoVenta == 'Mayorista'
        ? item.producto.precioVentaMayorista
        : item.producto.precioVentaDetal;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${item.stock.nombreCategoria} · ${item.stock.tipoProducto}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            Text(
              'Lote ${item.lote.numeroLote} · '
              '${item.lote.cantidadDisponible.toStringAsFixed(1)} '
              '${item.stock.unidadMedida} disp. · '
              '${item.cantidad.toStringAsFixed(2)} × '
              '\$${precio.toStringAsFixed(0)} = '
              '\$${(item.cantidad * precio).toStringAsFixed(0)}',
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 2,
              children: [
                IconButton(
                  tooltip: 'Disminuir cantidad',
                  visualDensity: VisualDensity.compact,
                  onPressed: onMenos,
                  icon: const Icon(Icons.remove_circle_outline, size: 20),
                ),
                SizedBox(
                  width: 76,
                  child: TextField(
                    controller: cantidadController,
                    textAlign: TextAlign.center,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d*([.,]\d{0,2})?$'),
                      ),
                    ],
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 9,
                      ),
                      border: OutlineInputBorder(),
                    ),
                    onChanged: onChanged,
                    onEditingComplete: onEditingComplete,
                  ),
                ),
                IconButton(
                  tooltip: 'Aumentar cantidad',
                  visualDensity: VisualDensity.compact,
                  onPressed: onMas,
                  icon: const Icon(Icons.add_circle_outline, size: 20),
                ),
                TextButton(
                  onPressed: onTodoElStock,
                  child: const Text('Todo el stock'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// TAB HISTORIAL — con búsqueda + filtro de estado
// ════════════════════════════════════════════════════════════
class _HistorialTab extends StatefulWidget {
  final bool canAnular;
  final bool canEditar;
  const _HistorialTab({required this.canAnular, required this.canEditar});

  @override
  State<_HistorialTab> createState() => _HistorialTabState();
}

class _HistorialTabState extends State<_HistorialTab> {
  final _searchCtrl = TextEditingController();
  String? _estadoFiltro; // null = Todas

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _reload() => context.read<VentaProvider>().cargar(
    busqueda: _searchCtrl.text,
    estado: _estadoFiltro == null ? null : _estadoFiltro == 'Activas',
  );

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<VentaProvider>();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: Row(
            children: [
              Expanded(
                child: FoSearchBar(
                  controller: _searchCtrl,
                  hint: 'Buscar por documento o cliente…',
                  onChanged: (_) => _reload(),
                  onClear: () {
                    _searchCtrl.clear();
                    _reload();
                  },
                ),
              ),
              const SizedBox(width: 8),
              // SizedBox fijo → Dropdown en Row sin assert 973
              SizedBox(
                width: 132,
                child: DropdownButtonFormField<String?>(
                  initialValue: _estadoFiltro,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Estado'),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Todas')),
                    DropdownMenuItem(value: 'Activas', child: Text('Activas')),
                    DropdownMenuItem(
                      value: 'Anuladas',
                      child: Text('Anuladas'),
                    ),
                  ],
                  onChanged: (v) {
                    setState(() => _estadoFiltro = v);
                    _reload();
                  },
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: prov.loading
              ? const FoLoadingState(label: 'Cargando ventas…')
              : prov.ventas.isEmpty
              ? const FoEmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'Sin ventas',
                  subtitle: 'No hay ventas con los filtros actuales.',
                )
              : RefreshIndicator(
                  onRefresh: () async => _reload(),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                    itemCount: prov.ventas.length,
                    itemBuilder: (_, i) => _VentaTile(
                      venta: prov.ventas[i],
                      canAnular: widget.canAnular,
                      canEditar: widget.canEditar,
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

// ─── Tile de venta ──────────────────────────────────────────
class _VentaTile extends StatelessWidget {
  final VentaEntity venta;
  final bool canAnular;
  final bool canEditar;

  const _VentaTile({
    required this.venta,
    required this.canAnular,
    required this.canEditar,
  });

  @override
  Widget build(BuildContext context) {
    final anulada = !venta.estado;

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: anulada
                ? Theme.of(context).colorScheme.tertiaryContainer
                : Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              '#${venta.idVenta}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: anulada
                    ? Theme.of(context).colorScheme.tertiary
                    : Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ),
        title: Text(
          venta.nombreCliente,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            decoration: anulada ? TextDecoration.lineThrough : null,
            color: anulada
                ? Theme.of(context).colorScheme.onSurfaceVariant
                : null,
          ),
        ),
        subtitle: Text(
          '${venta.tipoVenta} · ${venta.fechaVenta.toLocal().toString().substring(0, 16)}',
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '\$${venta.totalPagar.toStringAsFixed(0)}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            FoEstadoChip(estado: anulada ? 'Anulada' : 'Registrada'),
          ],
        ),
        onTap: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          builder: (_) => _DetalleVentaSheet(
            venta: venta,
            canAnular: canAnular,
            canEditar: canEditar,
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
// Sheet: detalle + edición (PATCH) + anulación + eliminar
// ════════════════════════════════════════════════════════════
class _DetalleVentaSheet extends StatefulWidget {
  final VentaEntity venta;
  final bool canAnular;
  final bool canEditar;

  const _DetalleVentaSheet({
    required this.venta,
    required this.canAnular,
    required this.canEditar,
  });

  @override
  State<_DetalleVentaSheet> createState() => _DetalleVentaSheetState();
}

class _DetalleVentaSheetState extends State<_DetalleVentaSheet> {
  VentaEntity? _ventaCompleta;
  bool _loading = true;
  bool _modoEdicion = false;

  final _docEditCtrl = TextEditingController();
  final _ivaEditCtrl = TextEditingController();
  final _descEditCtrl = TextEditingController();
  final _motivoCtrl = TextEditingController();
  String _tipoVentaEdit = 'Detal';

  @override
  void initState() {
    super.initState();
    _cargarDetalle();
  }

  @override
  void dispose() {
    _docEditCtrl.dispose();
    _ivaEditCtrl.dispose();
    _descEditCtrl.dispose();
    _motivoCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarDetalle() async {
    setState(() => _loading = true);
    try {
      final v = await context.read<VentaProvider>().repository.detalle(
        widget.venta.idVenta,
      );
      if (mounted) {
        setState(() {
          _ventaCompleta = v;
          _loading = false;
          _docEditCtrl.text = v.numeroDocumento;
          _ivaEditCtrl.text = v.iva.toStringAsFixed(0);
          _descEditCtrl.text = v.descuentoTotal.toStringAsFixed(0);
          _tipoVentaEdit = v.tipoVenta;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _guardarEdicion() async {
    final datos = <String, dynamic>{
      'numero_documento': _docEditCtrl.text.trim(),
      'tipo_venta': _tipoVentaEdit,
      'iva': double.tryParse(_ivaEditCtrl.text) ?? 0,
      'descuento_total': double.tryParse(_descEditCtrl.text) ?? 0,
    };
    final ok = await context.read<VentaProvider>().actualizar(
      widget.venta.idVenta,
      datos,
    );
    if (!mounted) return;
    if (ok) {
      await _cargarDetalle();
      setState(() => _modoEdicion = false);
      _snack('Venta actualizada.');
    } else {
      _snackError(context.read<VentaProvider>().error ?? 'Error al actualizar');
    }
  }

  Future<void> _anular() async {
    if (_motivoCtrl.text.trim().isEmpty) {
      _snackError('Ingrese el motivo de anulación.');
      return;
    }
    final ok = await context.read<VentaProvider>().anular(
      widget.venta.idVenta,
      _motivoCtrl.text.trim(),
    );
    if (!mounted) return;
    if (ok) {
      await _cargarDetalle();
      _snack('Venta anulada.');
    } else {
      _snackError(context.read<VentaProvider>().error ?? 'Error al anular');
    }
  }

  Future<void> _eliminar() async {
    final confirma = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar venta'),
        content: Text(
          '¿Eliminar definitivamente la venta #${widget.venta.idVenta}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.tertiary,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirma != true) return;
    final ok = await context.read<VentaProvider>().eliminar(
      widget.venta.idVenta,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context); // cierra sheet
      _snack('Venta eliminada.');
      context.read<VentaProvider>().cargar();
    } else {
      _snackError(context.read<VentaProvider>().error ?? 'Error al eliminar');
    }
  }

  void _snack(String msg) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(msg)));

  void _snackError(String msg) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );

  @override
  Widget build(BuildContext context) {
    final v = _ventaCompleta ?? widget.venta;
    final cs = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.95,
        builder: (_, scroll) => _loading
            ? const Center(child: FoLoadingState())
            : ListView(
                controller: scroll,
                padding: EdgeInsets.fromLTRB(
                  16,
                  4,
                  16,
                  24 + MediaQuery.of(context).viewInsets.bottom,
                ),
                children: [
                  const FoSheetHandle(),
                  const SizedBox(height: 8),
                  _buildCabecera(v),
                  const Divider(height: 20),
                  if (_modoEdicion && v.estado)
                    _buildFormEdicion()
                  else ...[
                    _buildVista(v),
                    const SizedBox(height: 16),
                    _buildBotones(v, cs),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _buildCabecera(VentaEntity v) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Venta #${v.idVenta}',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              '${v.nombreCliente} · ${v.tipoVenta}',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              v.fechaVenta.toLocal().toString().substring(0, 16),
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      FoEstadoChip(estado: v.estado ? 'Registrada' : 'Anulada'),
    ],
  );

  Widget _buildVista(VentaEntity v) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (v.detalle.isNotEmpty) ...[
        const FoSectionHeader(title: 'Productos'),
        ...v.detalle.map(
          (d) => Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    color: Theme.of(context).colorScheme.secondary,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${d.nombreCategoria} — ${d.presentacion}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          'Lote: ${d.numeroLote}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${d.cantidad.toStringAsFixed(1)} ${d.unidadMedida}',
                        textAlign: TextAlign.end,
                      ),
                      Text(
                        '\$${d.precioUnitario.toStringAsFixed(0)} / u',
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        '\$${(d.cantidad * d.precioUnitario).toStringAsFixed(0)}',
                        textAlign: TextAlign.end,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const Divider(height: 16),
      ],
      const FoSectionHeader(title: 'Resumen financiero'),
      _fila('IVA', '\$${v.iva.toStringAsFixed(0)}'),
      _fila('Descuento', '\$${v.descuentoTotal.toStringAsFixed(0)}'),
      const Divider(height: 8),
      _fila(
        'Total pagado',
        '\$${v.totalPagar.toStringAsFixed(0)}',
        bold: true,
        color: Theme.of(context).colorScheme.primary,
      ),
      if (v.pagos.isNotEmpty) ...[
        const SizedBox(height: 8),
        const FoSectionHeader(title: 'Pagos'),
        ...v.pagos.map(
          (p) => ListTile(
            dense: true,
            leading: Icon(
              p.metodo == 'Efectivo' ? Icons.money : Icons.account_balance,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: Text(p.metodo),
            subtitle: p.referencia != null ? Text(p.referencia!) : null,
            trailing: Text(
              '\$${p.montoRecibido.toStringAsFixed(0)}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
      if (!v.estado && v.motivoAnulacion != null) ...[
        const Divider(height: 16),
        _fila('Motivo anulación', v.motivoAnulacion!),
      ],
    ],
  );

  Widget _buildFormEdicion() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const FoSectionHeader(title: 'Editar venta'),
      const SizedBox(height: 10),
      FoTextField(
        controller: _docEditCtrl,
        label: 'Documento del cliente',
        prefixIcon: Icons.person_search,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      ),
      const SizedBox(height: 12),
      FoDropdown<String>(
        value: _tipoVentaEdit,
        label: 'Tipo de venta',
        items: const [
          DropdownMenuItem(value: 'Detal', child: Text('Detal')),
          DropdownMenuItem(value: 'Mayorista', child: Text('Mayorista')),
        ],
        onChanged: (v) {
          if (v != null) setState(() => _tipoVentaEdit = v);
        },
      ),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: FoTextField(
              controller: _ivaEditCtrl,
              label: 'IVA (\$)',
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FoTextField(
              controller: _descEditCtrl,
              label: 'Descuento (\$)',
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            ),
          ),
        ],
      ),
      const SizedBox(height: 4),
      Text(
        'El total se recalcula en el servidor.',
        style: TextStyle(
          fontSize: 11,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: 14),
      FoButtonRow(
        confirmLabel: 'Guardar cambios',
        confirmIcon: Icons.save_outlined,
        confirmColor: Theme.of(context).colorScheme.primary,
        loading: context.watch<VentaProvider>().loading,
        onCancel: () => setState(() => _modoEdicion = false),
        onConfirm: _guardarEdicion,
      ),
    ],
  );

  Widget _buildBotones(VentaEntity v, ColorScheme cs) => Column(
    children: [
      // Anulación (solo si está activa)
      if (v.estado && widget.canAnular) ...[
        FoSectionHeader(
          title: 'Anular venta',
          color: Theme.of(context).colorScheme.tertiary,
        ),
        const SizedBox(height: 6),
        FoTextField(
          controller: _motivoCtrl,
          label: 'Motivo de anulación *',
          maxLines: 2,
        ),
        const SizedBox(height: 8),
        FoOutlinedButton(
          label: 'Confirmar anulación',
          icon: Icons.cancel_outlined,
          color: Theme.of(context).colorScheme.tertiary,
          onPressed: _anular,
        ),
        const SizedBox(height: 10),
      ],
      // Eliminar (solo si ya está anulada)
      if (!v.estado) ...[
        FoOutlinedButton(
          label: 'Eliminar venta',
          icon: Icons.delete_outline,
          color: Theme.of(context).colorScheme.tertiary,
          onPressed: _eliminar,
        ),
        const SizedBox(height: 10),
      ],
      Row(
        children: [
          if (v.estado && widget.canEditar) ...[
            Expanded(
              child: FoOutlinedButton(
                label: 'Editar',
                icon: Icons.edit_outlined,
                onPressed: () => setState(() => _modoEdicion = true),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: FoFilledButton(
              label: 'Cerrar',
              backgroundColor: Theme.of(context).colorScheme.primary,
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    ],
  );

  Widget _fila(String label, String valor, {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 13,
            ),
          ),
          Flexible(
            child: Text(
              valor,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
