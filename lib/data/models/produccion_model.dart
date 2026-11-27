import '../../domain/entities/produccion_entity.dart';

double _d(dynamic v) => double.tryParse('$v') ?? 0.0;

class ProduccionModel extends ProduccionEntity {
  const ProduccionModel({
    required super.idProduccion,
    required super.idLoteOrigen,
    required super.fechaProduccion,
    required super.cantidadAProcesar,
    super.merma,
    required super.estado,
    super.fechaFinalizacion,
    super.observaciones,
    required super.numeroLote,
    required super.stockLoteOrigen,
    required super.usuario,
    super.detalle,
  });

  factory ProduccionModel.fromJson(Map<String, dynamic> j) {
    final rawDet = j['detalle'] as List<dynamic>? ?? [];
    return ProduccionModel(
      idProduccion:      j['id_produccion'] as int,
      idLoteOrigen:      j['id_lote_origen'] as int,
      fechaProduccion:   DateTime.parse(j['fecha_produccion'] as String),
      cantidadAProcesar: _d(j['cantidad_a_procesar']),
      merma:             j['merma'] != null ? _d(j['merma']) : null,
      estado:            j['estado'] as String,
      fechaFinalizacion: j['fecha_finalizacion'] != null
          ? DateTime.parse(j['fecha_finalizacion'] as String)
          : null,
      observaciones:    j['observaciones'] as String?,
      numeroLote:       j['numero_lote'] as String? ?? '',
      stockLoteOrigen:  _d(j['stock_lote_origen']),
      usuario:          j['usuario'] as String? ?? '',
      detalle: rawDet.map((d) {
        final m = d as Map<String, dynamic>;
        return DetalleProduccionEntity(
          idDetalleProduccion: m['id_detalle_produccion'] as int,
          idProducto:          m['id_producto'] as int,
          cantidadObtenida:    _d(m['cantidad_obtenida']),
          unidadMedida:        m['unidad_medida'] as String? ?? 'bolsa',
          presentacion:        m['presentacion'] as String? ?? '',
          tipoProducto:        m['tipo_producto'] as String? ?? '',
          nombreCategoria:     m['nombre_categoria'] as String? ?? '',
          idLote:              m['id_lote'] as int?,
          numeroLote:          m['numero_lote'] as String?,
        );
      }).toList(),
    );
  }
}
