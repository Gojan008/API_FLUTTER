import 'package:flutter/foundation.dart';

import '../../domain/entities/producto_entity.dart';
import '../../domain/entities/venta_entity.dart';
import '../../domain/repositories/venta_repository.dart';

class VentaProvider extends ChangeNotifier {
  // Expuesto para que las pantallas puedan llamar a métodos del repositorio
  // directamente (ej. detalle para el sheet maestro-detalle).
  final VentaRepository repository;
  VentaProvider(this.repository);

  List<VentaEntity> ventas = [];
  VentaEntity? ventaActual;
  bool loading = false;
  String? error;

  /// Calcula el total estimado del carrito según el tipo de venta.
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
      );
      ventaActual = v;
      ventas.insert(0, v);
      loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      error = e.toString();
      loading = false;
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
      return true;
    } catch (e) {
      error = e.toString();
      notifyListeners();
      return false;
    }
  }
}
