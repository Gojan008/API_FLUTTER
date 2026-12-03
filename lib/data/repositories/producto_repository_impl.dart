import '../../core/api_client.dart';
import '../../domain/entities/producto_entity.dart';
import '../../domain/repositories/producto_repository.dart';
import '../models/producto_model.dart';

class ProductoRepositoryImpl implements ProductoRepository {
  @override
  Future<List<ProductoEntity>> listar({
    String busqueda = '',
    bool? estado,
    String? tipoProducto,
  }) async {
    var path = '/api/productos?busqueda=$busqueda';
    if (estado != null) path += '&estado=$estado';
    if (tipoProducto != null && tipoProducto.isNotEmpty) {
      path += '&tipo_producto=$tipoProducto';
    }
    final list = await ApiClient.get(path) as List<dynamic>;
    return list.map((e) => ProductoModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<ProductoEntity> detalle(int id) async {
    final json = await ApiClient.get('/api/productos/$id') as Map<String, dynamic>;
    return ProductoModel.fromJson(json);
  }

  @override
  Future<List<StockProductoEntity>> stock() async {
    final list = await ApiClient.get('/api/productos/stock') as List<dynamic>;
    return list.map((e) => StockProductoModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<ProductoEntity> crear(Map<String, dynamic> datos) async {
    final json = await ApiClient.post('/api/productos', datos) as Map<String, dynamic>;
    return ProductoModel.fromJson(json);
  }

  @override
  Future<ProductoEntity> editar(int id, Map<String, dynamic> datos) async {
    final json = await ApiClient.put('/api/productos/$id', datos) as Map<String, dynamic>;
    return ProductoModel.fromJson(json);
  }

  @override
  Future<ProductoEntity> cambiarEstado(int id, bool estado) async {
    final json = await ApiClient.patch('/api/productos/$id/estado', {'estado': estado})
        as Map<String, dynamic>;
    return ProductoModel.fromJson(json);
  }

  @override
  Future<void> eliminar(int id) async {
    await ApiClient.delete('/api/productos/$id');
  }
}
