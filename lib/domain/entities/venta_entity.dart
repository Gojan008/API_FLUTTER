/// Lote disponible para venta (cargado desde GET /api/catalogos/productos/:id/lotes)
class LoteDisponibleEntity {
  final int idLote;
  final String numeroLote;
  final double cantidadDisponible;
  final DateTime fechaVencimiento;
  final String nombreUbicacion;

  const LoteDisponibleEntity({
    required this.idLote,
    required this.numeroLote,
    required this.cantidadDisponible,
    required this.fechaVencimiento,
    required this.nombreUbicacion,
  });
}

class ItemVentaEntity {
  final int idProducto;
  final double cantidad;
  final int? idLote; // si null → el backend elige FEFO

  const ItemVentaEntity({
    required this.idProducto,
    required this.cantidad,
    this.idLote,
  });
}

class PagoVentaEntity {
  final String metodo; // Efectivo | Transferencia
  final double montoRecibido;
  final String? referencia;

  const PagoVentaEntity({
    required this.metodo,
    required this.montoRecibido,
    this.referencia,
  });
}

class DetalleVentaEntity {
  final int idDetalleVenta;
  final int idProducto;
  final int idLote;
  final double cantidad;
  final String unidadMedida;
  final double precioUnitario;
  final String presentacion;
  final String nombreCategoria;
  final String numeroLote;

  const DetalleVentaEntity({
    required this.idDetalleVenta,
    required this.idProducto,
    required this.idLote,
    required this.cantidad,
    required this.unidadMedida,
    required this.precioUnitario,
    required this.presentacion,
    required this.nombreCategoria,
    required this.numeroLote,
  });
}

class VentaEntity {
  final int idVenta;
  final String numeroDocumento;
  final String nombreCliente;
  final String tipoVenta; // Detal | Mayorista
  final DateTime fechaVenta;
  final double iva;
  final double descuentoTotal;
  final double totalPagar;
  final bool estado;
  final String? motivoAnulacion;
  final String usuario;
  final List<DetalleVentaEntity> detalle;
  final List<PagoVentaEntity> pagos;

  const VentaEntity({
    required this.idVenta,
    required this.numeroDocumento,
    required this.nombreCliente,
    required this.tipoVenta,
    required this.fechaVenta,
    this.iva = 0,
    this.descuentoTotal = 0,
    required this.totalPagar,
    required this.estado,
    this.motivoAnulacion,
    required this.usuario,
    this.detalle = const [],
    this.pagos = const [],
  });
}
