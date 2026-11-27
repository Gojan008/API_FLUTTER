class DetalleProduccionEntity {
  final int idDetalleProduccion;
  final int idProducto;
  final double cantidadObtenida;
  final String unidadMedida;
  final String presentacion;
  final String tipoProducto;
  final String nombreCategoria;
  final int? idLote;
  final String? numeroLote;

  const DetalleProduccionEntity({
    required this.idDetalleProduccion,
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
  final String estado;           // En proceso | Finalizada | Anulada
  final DateTime? fechaFinalizacion;
  final String? observaciones;
  final String numeroLote;
  final double stockLoteOrigen;
  final String usuario;
  final List<DetalleProduccionEntity> detalle;

  const ProduccionEntity({
    required this.idProduccion,
    required this.idLoteOrigen,
    required this.fechaProduccion,
    required this.cantidadAProcesar,
    this.merma,
    required this.estado,
    this.fechaFinalizacion,
    this.observaciones,
    required this.numeroLote,
    required this.stockLoteOrigen,
    required this.usuario,
    this.detalle = const [],
  });
}
