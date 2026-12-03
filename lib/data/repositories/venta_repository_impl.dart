import '../../core/api_client.dart';
import '../../domain/entities/venta_entity.dart';
import '../../domain/repositories/venta_repository.dart';
import '../models/venta_model.dart';

double _d(dynamic v) => double.tryParse('$v') ?? 0.0;

class VentaRepositoryImpl implements VentaRepository {
  @override
  Future<List<VentaEntity>> listar({String busqueda = '', bool? estado}) async {
    var path = '/api/ventas?busqueda=$busqueda';
    if (estado != null) path += '&estado=$estado';
    final list = await ApiClient.get(path) as List<dynamic>;
    return list
        .map((e) => VentaModel.fromJson(e as Map<String, dynamic>))
        .toList();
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
    double iva = 0,
    double descuentoTotal = 0,
    DateTime? fechaVenta,
  }) async {
    final json = await ApiClient.post('/api/ventas', {
      'numero_documento': numeroDocumento,
      'tipo_venta': tipoVenta,
      if (fechaVenta != null) 'fecha_venta': fechaVenta.toIso8601String(),
      'iva': iva,
      'descuento_total': descuentoTotal,
      'items': items
          .map(
            (i) => {
              'id_producto': i.idProducto,
              'cantidad': i.cantidad,
              if (i.idLote != null) 'id_lote': i.idLote,
            },
          )
          .toList(),
      'pagos': pagos
          .map(
            (p) => {
              'metodo': p.metodo,
              'monto_recibido': p.montoRecibido,
              if (p.referencia != null) 'referencia': p.referencia,
            },
          )
          .toList(),
    }) as Map<String, dynamic>;
    return VentaModel.fromJson(json);
  }

  @override
  Future<VentaEntity> actualizar(int id, Map<String, dynamic> datos) async {
    final json =
        await ApiClient.patch('/api/ventas/$id', datos) as Map<String, dynamic>;
    return VentaModel.fromJson(json);
  }

  @override
  Future<VentaEntity> anular(int id, String motivo) async {
    final json = await ApiClient.patch('/api/ventas/$id/anular', {
      'motivo_anulacion': motivo,
    }) as Map<String, dynamic>;
    return VentaModel.fromJson(json);
  }

  @override
  Future<List<LoteDisponibleEntity>> listarLotes(int idProducto) async {
    final list = await ApiClient.get(
      '/api/catalogos/productos/$idProducto/lotes',
    ) as List<dynamic>;
    return list.map((e) {
      final m = e as Map<String, dynamic>;
      return LoteDisponibleEntity(
        idLote: m['id_lote'] as int,
        numeroLote: m['numero_lote'] as String,
        cantidadDisponible: _d(m['cantidad_disponible']),
        fechaVencimiento: DateTime.parse(m['fecha_vencimiento'] as String),
        nombreUbicacion: m['nombre_ubicacion'] as String? ?? '',
      );
    }).toList();
  }

  @override
  Future<void> eliminar(int id) async {
    await ApiClient.delete('/api/ventas/$id');
  }
}
