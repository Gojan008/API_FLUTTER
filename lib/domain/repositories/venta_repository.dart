import '../entities/venta_entity.dart';

abstract class VentaRepository {
  Future<List<VentaEntity>> listar({String busqueda, bool? estado});
  Future<VentaEntity> detalle(int id);
  Future<VentaEntity> crear({
    required String numeroDocumento,
    required String tipoVenta,
    required List<ItemVentaEntity> items,
    required List<PagoVentaEntity> pagos,
  });
  Future<VentaEntity> anular(int id, String motivo);
}
