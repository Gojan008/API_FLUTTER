class ResumenVentasEntity {
  final int cantidad;
  final double importe;
  const ResumenVentasEntity({required this.cantidad, required this.importe});
}

class Top5ProductoEntity {
  final int idProducto;
  final String nombreCategoria;
  final String tipoProducto;
  final String presentacion;
  final String unidadMedida;
  final double cantidadVendida;
  final double importeVendido;
  const Top5ProductoEntity({
    required this.idProducto,
    required this.nombreCategoria,
    required this.tipoProducto,
    required this.presentacion,
    required this.unidadMedida,
    required this.cantidadVendida,
    required this.importeVendido,
  });
}

class AlertaStockEntity {
  final int idProducto;
  final String nombreCategoria;
  final String tipoProducto;
  final String presentacion;
  final String unidadMedida;
  final double stockVendible;
  final double stockMinimo;
  const AlertaStockEntity({
    required this.idProducto,
    required this.nombreCategoria,
    required this.tipoProducto,
    required this.presentacion,
    required this.unidadMedida,
    required this.stockVendible,
    required this.stockMinimo,
  });
}

class AlertaVencimientoEntity {
  final int idLote;
  final String numeroLote;
  final String fechaVencimiento;
  final double cantidadDisponible;
  final int diasRestantes;
  final String nombreCategoria;
  final String tipoProducto;
  final String nombreUbicacion;
  const AlertaVencimientoEntity({
    required this.idLote,
    required this.numeroLote,
    required this.fechaVencimiento,
    required this.cantidadDisponible,
    required this.diasRestantes,
    required this.nombreCategoria,
    required this.tipoProducto,
    required this.nombreUbicacion,
  });
}

class DashboardResumenEntity {
  final ResumenVentasEntity ventasDia;
  final ResumenVentasEntity ventasMes;
  final double ingresosMes;
  final double costosMes;
  final double utilidadMes;
  final List<Top5ProductoEntity> top5Productos;
  final List<AlertaStockEntity> alertasStockBajo;
  final List<AlertaVencimientoEntity> alertasVencimiento;

  const DashboardResumenEntity({
    required this.ventasDia,
    required this.ventasMes,
    required this.ingresosMes,
    required this.costosMes,
    required this.utilidadMes,
    required this.top5Productos,
    required this.alertasStockBajo,
    required this.alertasVencimiento,
  });
}
