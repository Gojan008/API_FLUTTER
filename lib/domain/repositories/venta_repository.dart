import '../entities/venta_entity.dart';

abstract class VentaRepository {
  Future<List<VentaEntity>> listar({String busqueda, bool? estado});
  Future<VentaEntity> detalle(int id);
  Future<VentaEntity> crear({
    required String numeroDocumento,
    required String tipoVenta,
    required List<ItemVentaEntity> items,
    required List<PagoVentaEntity> pagos,
    double iva,
    double descuentoTotal,
    DateTime? fechaVenta,
  });
  Future<VentaEntity> actualizar(int id, Map<String, dynamic> datos);
  Future<VentaEntity> anular(int id, String motivo);
  Future<List<LoteDisponibleEntity>> listarLotes(int idProducto);
  Future<void> eliminar(int id);
}
