import '../../domain/entities/produccion_entity.dart';

double _d(dynamic value, String field) {
  if (value is num) return value.toDouble();
  final parsed = double.tryParse('$value');
  if (parsed != null) return parsed;
  throw FormatException(
    'La respuesta de producción contiene un valor inválido en "$field".',
  );
}

double? _dOrNull(dynamic value, String field) =>
    value == null ? null : _d(value, field);

int _int(dynamic value, String field) {
  if (value is int) return value;
  if (value is num && value == value.roundToDouble()) return value.toInt();
  final parsed = int.tryParse('$value');
  if (parsed != null) return parsed;
  throw FormatException(
    'La respuesta de producción contiene un valor inválido en "$field".',
  );
}

int? _intOrNull(dynamic value, String field) =>
    value == null ? null : _int(value, field);

DateTime _date(dynamic value, String field) {
  final parsed = DateTime.tryParse('$value');
  if (parsed != null) return parsed;
  throw FormatException(
    'La respuesta de producción contiene una fecha inválida en "$field".',
  );
}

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
    final rawDet = j['detalle'] ?? const <dynamic>[];
    if (rawDet is! List) {
      throw const FormatException(
        'La respuesta de producción contiene un detalle que no es una lista.',
      );
    }
    final rawIdProduccion = _int(j['id_produccion'], 'id_produccion');
    final rawFechaProduccion = _date(j['fecha_produccion'], 'fecha_produccion');
    return ProduccionModel(
      idProduccion: rawIdProduccion,
      idLoteOrigen: _int(j['id_lote_origen'], 'id_lote_origen'),
      fechaProduccion: rawFechaProduccion,
      cantidadAProcesar: _d(j['cantidad_a_procesar'], 'cantidad_a_procesar'),
      merma: _dOrNull(j['merma'], 'merma'),
      mermaEstimada: _dOrNull(j['merma_estimada'], 'merma_estimada'),
      cantidadEstimadaCongelada: _dOrNull(
        j['cantidad_estimada_congelada'],
        'cantidad_estimada_congelada',
      ),
      estado: j['estado'] as String,
      fechaFinalizacion: j['fecha_finalizacion'] != null
          ? _date(j['fecha_finalizacion'], 'fecha_finalizacion')
          : null,
      observaciones: j['observaciones'] as String?,
      numeroLote: j['numero_lote'] as String? ?? '',
      idProductoSalida: _intOrNull(
        j['id_producto_salida'],
        'id_producto_salida',
      ),
      categoriaSalida: j['categoria_salida'] as String?,
      presentacionSalida: j['presentacion_salida'] as String?,
      unidadMedidaSalida: j['unidad_medida_salida'] as String?,
      pesoUnidadSalidaKg: _dOrNull(
        j['peso_unidad_salida_kg'],
        'peso_unidad_salida_kg',
      ),
      stockLoteOrigen: j['stock_lote_origen'] == null
          ? 0
          : _d(j['stock_lote_origen'], 'stock_lote_origen'),
      usuario: j['usuario'] as String? ?? '',
      detalle: rawDet.map((d) {
        if (d is! Map<String, dynamic>) {
          throw const FormatException(
            'Un detalle de producción no es un objeto JSON.',
          );
        }
        final m = d;
        return DetalleProduccionEntity(
          idDetalleProduccion: _int(
            m['id_detalle_produccion'],
            'id_detalle_produccion',
          ),
          idProduccion: m['id_produccion'] == null
              ? rawIdProduccion
              : _int(m['id_produccion'], 'id_produccion'),
          idProducto: _int(m['id_producto'], 'id_producto'),
          cantidadObtenida: _d(m['cantidad_obtenida'], 'cantidad_obtenida'),
          unidadMedida: m['unidad_medida'] as String? ?? 'bolsa',
          presentacion: m['presentacion'] as String? ?? '',
          tipoProducto: m['tipo_producto'] as String? ?? '',
          nombreCategoria: m['nombre_categoria'] as String? ?? '',
          idLote: _intOrNull(m['id_lote'], 'id_lote'),
          numeroLote: m['numero_lote'] as String?,
        );
      }).toList(),
    );
  }
}
