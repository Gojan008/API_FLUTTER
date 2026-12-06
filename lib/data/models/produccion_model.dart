import '../../domain/entities/produccion_entity.dart';

double _d(dynamic v) => double.tryParse('$v') ?? 0.0;
double? _dOrNull(dynamic v) => v == null ? null : double.tryParse('$v');

class ProduccionModel extends ProduccionEntity {
  const ProduccionModel({
    required super.idProduccion,
    required super.idLoteOrigen,
    required super.fechaProduccion,
    required super.cantidadAProcesar,
    super.merma,
    super.mermaEstimada,
    super.cantidadEstimadaCongelada,
    required super.estado,
    super.fechaFinalizacion,
    super.observaciones,
    required super.numeroLote,
    super.idProductoSalida,
    super.categoriaSalida,
    super.presentacionSalida,
    super.unidadMedidaSalida,
    super.pesoUnidadSalidaKg,
    super.stockLoteOrigen,
    required super.usuario,
    super.detalle,
  });

  factory ProduccionModel.fromJson(Map<String, dynamic> j) {
    final rawDet = j['detalle'] as List<dynamic>? ?? [];
    return ProduccionModel(
      idProduccion: j['id_produccion'] as int,
      idLoteOrigen: j['id_lote_origen'] as int,
      fechaProduccion: DateTime.parse(j['fecha_produccion'] as String),
      cantidadAProcesar: _d(j['cantidad_a_procesar']),
      merma: _dOrNull(j['merma']),
      mermaEstimada: _dOrNull(j['merma_estimada']),
      cantidadEstimadaCongelada: _dOrNull(j['cantidad_estimada_congelada']),
      estado: j['estado'] as String,
      fechaFinalizacion: j['fecha_finalizacion'] != null
          ? DateTime.parse(j['fecha_finalizacion'] as String)
          : null,
      observaciones: j['observaciones'] as String?,
      numeroLote: j['numero_lote'] as String? ?? '',
      idProductoSalida: j['id_producto_salida'] as int?,
      categoriaSalida: j['categoria_salida'] as String?,
      presentacionSalida: j['presentacion_salida'] as String?,
      unidadMedidaSalida: j['unidad_medida_salida'] as String?,
      pesoUnidadSalidaKg: _dOrNull(j['peso_unidad_salida_kg']),
      stockLoteOrigen: _d(j['stock_lote_origen']),
      usuario: j['usuario'] as String? ?? '',
      detalle: rawDet.map((d) {
        final m = d as Map<String, dynamic>;
        return DetalleProduccionEntity(
          idDetalleProduccion: m['id_detalle_produccion'] as int,
          idProduccion: m['id_produccion'] as int? ?? j['id_produccion'] as int,
          idProducto: m['id_producto'] as int,
          cantidadObtenida: _d(m['cantidad_obtenida']),
          unidadMedida: m['unidad_medida'] as String? ?? 'bolsa',
          presentacion: m['presentacion'] as String? ?? '',
          tipoProducto: m['tipo_producto'] as String? ?? '',
          nombreCategoria: m['nombre_categoria'] as String? ?? '',
          idLote: m['id_lote'] as int?,
          numeroLote: m['numero_lote'] as String?,
        );
      }).toList(),
    );
  }
}
