class DetalleProduccionEntity {
  final int idDetalleProduccion;
  final int idProduccion;
  final int idProducto;
  final double cantidadObtenida;
  final String unidadMedida; // 'bolsa' o 'kg'
  final String presentacion;
  final String tipoProducto;
  final String nombreCategoria;
  final int? idLote;
  final String? numeroLote;

  const DetalleProduccionEntity({
    required this.idDetalleProduccion,
    required this.idProduccion,
    required this.idProducto,
    required this.cantidadObtenida,
    required this.unidadMedida,
    required this.presentacion,
    required this.tipoProducto,
    required this.nombreCategoria,
    this.idLote,
    this.numeroLote,
  });
}

class ProduccionEntity {
  final int idProduccion;
  final int idLoteOrigen;
  final DateTime fechaProduccion;
  final double cantidadAProcesar;
  final double? merma;
  final double? mermaEstimada;
  final double? cantidadEstimadaCongelada;
  final String estado; // En proceso | Finalizada | Anulada
  final DateTime? fechaFinalizacion;
  final String? observaciones;
  final String numeroLote;
  final int? idProductoSalida;
  final String? categoriaSalida;
  final String? presentacionSalida;
  final String? unidadMedidaSalida;
  final double? pesoUnidadSalidaKg;
  final double stockLoteOrigen; // solo viene en detalle (findById)
  final String usuario;
  final List<DetalleProduccionEntity> detalle;

  const ProduccionEntity({
    required this.idProduccion,
    required this.idLoteOrigen,
    required this.fechaProduccion,
    required this.cantidadAProcesar,
    this.merma,
    this.mermaEstimada,
    this.cantidadEstimadaCongelada,
    required this.estado,
    this.fechaFinalizacion,
    this.observaciones,
    required this.numeroLote,
    this.idProductoSalida,
    this.categoriaSalida,
    this.presentacionSalida,
    this.unidadMedidaSalida,
    this.pesoUnidadSalidaKg,
    this.stockLoteOrigen = 0,
    required this.usuario,
    this.detalle = const [],
  });
}
