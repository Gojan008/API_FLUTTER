import 'package:flutter/foundation.dart';

import '../../domain/entities/producto_entity.dart';
import '../../domain/entities/venta_entity.dart';
import '../../domain/repositories/venta_repository.dart';
import 'dashboard_provider.dart';
import 'producto_provider.dart';

class VentaProvider extends ChangeNotifier {
  final VentaRepository repository;
  VentaProvider(this.repository);

  /// Referencia inyectada al DashboardProvider para refresco automático.
  DashboardProvider? dashboardProvider;

  List<VentaEntity> ventas = [];
  VentaEntity? ventaActual;

  /// Lotes disponibles por producto (cacheados mientras está abierto el formulario).
  List<LoteDisponibleEntity> lotesDisponibles = [];

  bool loading = false;
  bool loadingLotes = false;
  String? error;

  void limpiarSesion() {
    ventas = [];
    ventaActual = null;
    lotesDisponibles = [];
    loading = false;
    loadingLotes = false;
    error = null;
    notifyListeners();
  }

  // ── Helpers de cálculo ──────────────────────────────────────────────────

  /// Total estimado del carrito según tipo de venta.
  double calcularTotal(
    Map<int, double> carrito,
    List<ProductoEntity> productos,
    String tipoVenta,
  ) {
    double total = 0;
    for (final entry in carrito.entries) {
      final prod = productos
          .where((p) => p.idProducto == entry.key)
          .firstOrNull;
      if (prod == null) continue;
      final precio = tipoVenta == 'Mayorista'
          ? prod.precioVentaMayorista
          : prod.precioVentaDetal;
      total += entry.value * precio;
    }
    return total;
  }

  /// Valida stock del carrito; devuelve mensaje de error o null si es válido.
  String? validarStockCarrito(
    Map<int, double> carrito,
    List<StockProductoEntity> stock,
  ) {
    for (final entry in carrito.entries) {
      final itemStock = stock
          .where((s) => s.idProducto == entry.key)
          .firstOrNull;
      if (itemStock == null) {
        return 'Producto #${entry.key} sin stock disponible.';
      }
      if (entry.value > itemStock.stockVendible) {
        return 'Stock insuficiente para ${itemStock.nombreCategoria} '
            '${itemStock.tipoProducto} (disponible: '
            '${itemStock.stockVendible.toStringAsFixed(1)} ${itemStock.unidadMedida}).';
      }
    }
    return null;
  }

  // ── CRUD ────────────────────────────────────────────────────────────────

  Future<void> cargar({String busqueda = '', bool? estado}) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      ventas = await repository.listar(busqueda: busqueda, estado: estado);
    } catch (e) {
      error = e.toString();
      if (kDebugMode) debugPrint('VentaProvider.cargar -> $e');
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> crear({
    required String numeroDocumento,
    required String tipoVenta,
    required List<ItemVentaEntity> items,
    required List<PagoVentaEntity> pagos,
    double iva = 0,
    double descuentoTotal = 0,
    DateTime? fechaVenta,
  }) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final v = await repository.crear(
        numeroDocumento: numeroDocumento,
        tipoVenta: tipoVenta,
        items: items,
        pagos: pagos,
        iva: iva,
        descuentoTotal: descuentoTotal,
        fechaVenta: fechaVenta,
      );
      ventaActual = v;
      ventas.insert(0, v);
      loading = false;
      notifyListeners();
      // Refresca el dashboard en segundo plano sin bloquear la UI
      dashboardProvider?.refrescarSilencioso();
      return true;
    } catch (e) {
      error = e.toString();
      loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> actualizar(int id, Map<String, dynamic> datos) async {
    error = null;
    try {
      final v = await repository.actualizar(id, datos);
      final i = ventas.indexWhere((x) => x.idVenta == id);
      if (i != -1) ventas[i] = v;
      notifyListeners();
      return true;
    } catch (e) {
      error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> anular(int id, String motivo) async {
    error = null;
    try {
      final v = await repository.anular(id, motivo);
      final i = ventas.indexWhere((x) => x.idVenta == id);
      if (i != -1) ventas[i] = v;
      notifyListeners();
      // Refresca el dashboard en segundo plano
      dashboardProvider?.refrescarSilencioso();
      return true;
    } catch (e) {
      error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> eliminar(int id) async {
    error = null;
    try {
      await repository.eliminar(id);
      ventas.removeWhere((v) => v.idVenta == id);
      notifyListeners();
      return true;
    } catch (e) {
      error = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Carga los lotes disponibles para un producto (para el dropdown de selección).
  Future<void> cargarLotes(int idProducto) async {
    loadingLotes = true;
    lotesDisponibles = [];
    notifyListeners();
    try {
      lotesDisponibles = await repository.listarLotes(idProducto);
    } catch (e) {
      if (kDebugMode) debugPrint('VentaProvider.cargarLotes -> $e');
    } finally {
      loadingLotes = false;
      notifyListeners();
    }
  }

  void limpiarLotes() {
    lotesDisponibles = [];
    notifyListeners();
  }

  /// Recarga stock de productos y limpia la caché de lotes por producto.
  /// Llamar después de finalizar una producción para que el POS vea
  /// los nuevos lotes congelados de inmediato.
  Future<void> recargarStockYLotes(ProductoProvider productoProvider) async {
    // 1. Invalidar caché de lotes — el POS pedirá lotes frescos la próxima vez
    limpiarLotes();
    // 2. Recargar stock visible en el catálogo del POS
    await productoProvider.cargarStock();
  }
}
