import '../entities/producto_entity.dart';

abstract class ProductoRepository {
  Future<List<ProductoEntity>> listar({String busqueda, bool? estado, String? tipoProducto});
  Future<ProductoEntity> detalle(int id);
  Future<List<StockProductoEntity>> stock();
  Future<ProductoEntity> crear(Map<String, dynamic> datos);
  Future<ProductoEntity> editar(int id, Map<String, dynamic> datos);
  Future<ProductoEntity> cambiarEstado(int id, bool estado);
  Future<void> eliminar(int id);
}
