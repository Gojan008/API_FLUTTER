import 'package:flutter/foundation.dart';
import '../../core/api_client.dart';
import '../../domain/entities/producto_entity.dart';
import '../../domain/repositories/producto_repository.dart';

class ProductoProvider extends ChangeNotifier {
  final ProductoRepository repository;
  ProductoProvider(this.repository);

  List<ProductoEntity> productos = [];
  List<StockProductoEntity> stockList = [];
  List<Map<String, dynamic>> categorias = [];
  bool loading = false;
  String? error;

  void limpiarSesion() {
    productos = [];
    stockList = [];
    categorias = [];
    loading = false;
    error = null;
    notifyListeners();
  }

  Future<void> cargarCategorias() async {
    try {
      final res = await ApiClient.get('/api/categorias');
      if (res is List) {
        categorias = res.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        notifyListeners();
      }
    } catch (_) {
      categorias = [
        {'id_categoria': 1, 'nombre_categoria': 'Calibre 1'},
        {'id_categoria': 2, 'nombre_categoria': 'Calibre 2'},
        {'id_categoria': 3, 'nombre_categoria': 'Calibre 3'},
        {'id_categoria': 4, 'nombre_categoria': 'Jumbo'},
      ];
      notifyListeners();
    }
  }

  Future<void> cargarProductos({String busqueda = '', bool? estado}) async {
    loading = true; error = null; notifyListeners();
    try {
      productos = await repository.listar(busqueda: busqueda, estado: estado);
    } catch (e) {
      error = e.toString();
      if (kDebugMode) debugPrint('ProductoProvider.cargar -> $e');
    } finally { loading = false; notifyListeners(); }
  }

  Future<void> cargarStock() async {
    loading = true; error = null; notifyListeners();
    try {
      stockList = await repository.stock();
    } catch (e) {
      error = e.toString();
    } finally { loading = false; notifyListeners(); }
  }

  Future<bool> crear(Map<String, dynamic> datos) async {
    error = null;
    try {
      final p = await repository.crear(datos);
      productos.add(p);
      notifyListeners();
      return true;
    } catch (e) { error = e.toString(); notifyListeners(); return false; }
  }

  Future<bool> editar(int id, Map<String, dynamic> datos) async {
    error = null;
    try {
      final p = await repository.editar(id, datos);
      final i = productos.indexWhere((x) => x.idProducto == id);
      if (i != -1) productos[i] = p;
      notifyListeners();
      return true;
    } catch (e) { error = e.toString(); notifyListeners(); return false; }
  }

  Future<bool> cambiarEstado(int id, bool estado) async {
    error = null;
    try {
      final p = await repository.cambiarEstado(id, estado);
      final i = productos.indexWhere((x) => x.idProducto == id);
      if (i != -1) productos[i] = p;
      notifyListeners();
      return true;
    } catch (e) { error = e.toString(); notifyListeners(); return false; }
  }

  Future<bool> eliminar(int id) async {
    error = null;
    try {
      await repository.eliminar(id);
      productos.removeWhere((p) => p.idProducto == id);
      notifyListeners();
      return true;
    } catch (e) {
      error = e.toString();
      notifyListeners();
      return false;
    }
  }
}
