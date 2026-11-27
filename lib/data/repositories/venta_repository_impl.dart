import '../../core/api_client.dart';
import '../../domain/entities/venta_entity.dart';
import '../../domain/repositories/venta_repository.dart';
import '../models/venta_model.dart';

class VentaRepositoryImpl implements VentaRepository {
  @override
  Future<List<VentaEntity>> listar({String busqueda = '', bool? estado}) async {
    var path = '/api/ventas?busqueda=$busqueda';
    if (estado != null) path += '&estado=$estado';
    final list = await ApiClient.get(path) as List<dynamic>;
    return list.map((e) => VentaModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<VentaEntity> detalle(int id) async {
    final json = await ApiClient.get('/api/ventas/$id') as Map<String, dynamic>;
    return VentaModel.fromJson(json);
  }

  @override
  Future<VentaEntity> crear({
    required String numeroDocumento,
    required String tipoVenta,
    required List<ItemVentaEntity> items,
    required List<PagoVentaEntity> pagos,
  }) async {
    final json = await ApiClient.post('/api/ventas', {
      'numero_documento': numeroDocumento,
      'tipo_venta': tipoVenta,
      'items': items.map((i) => {'id_producto': i.idProducto, 'cantidad': i.cantidad}).toList(),
      'pagos': pagos.map((p) => {
            'metodo': p.metodo,
            'monto_recibido': p.montoRecibido,
            if (p.referencia != null) 'referencia': p.referencia,
          }).toList(),
    }) as Map<String, dynamic>;
    return VentaModel.fromJson(json);
  }

  @override
  Future<VentaEntity> anular(int id, String motivo) async {
    final json = await ApiClient.patch(
      '/api/ventas/$id/anular',
      {'motivo_anulacion': motivo},
    ) as Map<String, dynamic>;
    return VentaModel.fromJson(json);
  }
}
