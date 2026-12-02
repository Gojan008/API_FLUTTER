import '../../domain/entities/venta_entity.dart';

double _d(dynamic v) => double.tryParse('$v') ?? 0.0;

class VentaModel extends VentaEntity {
  const VentaModel({
    required super.idVenta,
    required super.numeroDocumento,
    required super.nombreCliente,
    required super.tipoVenta,
    required super.fechaVenta,
    super.iva,
    super.descuentoTotal,
    required super.totalPagar,
    required super.estado,
    super.motivoAnulacion,
    required super.usuario,
    super.detalle,
    super.pagos,
  });

  factory VentaModel.fromJson(Map<String, dynamic> j) {
    final rawDet = j['detalle'] as List<dynamic>? ?? [];
    final rawPagos = j['pagos'] as List<dynamic>? ?? [];

    return VentaModel(
      idVenta: j['id_venta'] as int,
      numeroDocumento: j['numero_documento'] as String,
      nombreCliente: j['nombre_cliente'] as String? ?? '',
      tipoVenta: j['tipo_venta'] as String,
      fechaVenta: DateTime.parse(j['fecha_venta'] as String),
      iva: _d(j['iva']),
      descuentoTotal: _d(j['descuento_total']),
      totalPagar: _d(j['total_pagar']),
      estado: j['estado'] as bool? ?? true,
      motivoAnulacion: j['motivo_anulacion'] as String?,
      usuario: j['usuario'] as String? ?? '',
      detalle: rawDet.map((d) {
        final m = d as Map<String, dynamic>;
        return DetalleVentaEntity(
          idDetalleVenta: m['id_detalle_venta'] as int,
          idProducto: m['id_producto'] as int,
          idLote: m['id_lote'] as int,
          cantidad: _d(m['cantidad']),
          unidadMedida: m['unidad_medida'] as String,
          precioUnitario: _d(m['precio_unitario']),
          presentacion: m['presentacion'] as String? ?? '',
          nombreCategoria: m['nombre_categoria'] as String? ?? '',
          numeroLote: m['numero_lote'] as String? ?? '',
        );
      }).toList(),
      pagos: rawPagos.map((p) {
        final m = p as Map<String, dynamic>;
        return PagoVentaEntity(
          metodo: m['metodo_pago'] as String,
          montoRecibido: _d(m['monto_recibido']),
          referencia: m['referencia'] as String?,
        );
      }).toList(),
    );
  }
}
