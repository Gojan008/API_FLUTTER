// ── Periodo selector ────────────────────────────────────────
enum PeriodoDashboard { dia, semana, mes, anio }

// ── Resúmenes de ventas por periodo ─────────────────────────
class ResumenVentasEntity {
  final int cantidad;
  final double importe;
  const ResumenVentasEntity({required this.cantidad, required this.importe});
}

// ── Desglose tipo de venta del mes ──────────────────────────
class DesgloseTipoVentaEntity {
  final int detalCantidad;
  final double detalImporte;
  final int mayoristaCantidad;
  final double mayoristaImporte;
  const DesgloseTipoVentaEntity({
    this.detalCantidad = 0,
    this.detalImporte = 0,
    this.mayoristaCantidad = 0,
    this.mayoristaImporte = 0,
  });
}

// ── Un punto de la tendencia de los últimos 7 días ──────────
class PuntoTendenciaEntity {
  final String dia; // YYYY-MM-DD
  final int cantidad;
  final double importe;
  const PuntoTendenciaEntity({
    required this.dia,
    required this.cantidad,
    required this.importe,
  });
}

// ── Stock por tipo de producto ───────────────────────────────
class StockTipoEntity {
  final double vendible;
  final double vencido;
  const StockTipoEntity({this.vendible = 0, this.vencido = 0});
}

// ── Producción reciente ──────────────────────────────────────
class ProduccionRecienteEntity {
  final int idProduccion;
  final DateTime? fechaProduccion;
  final String estado;
  final double cantidadAProcesar;
  final double? merma;
  final String numeroLote;
  final double totalObtenido;
  final String unidadMedida;

  const ProduccionRecienteEntity({
    required this.idProduccion,
    this.fechaProduccion,
    required this.estado,
    required this.cantidadAProcesar,
    this.merma,
    required this.numeroLote,
    required this.totalObtenido,
    required this.unidadMedida,
  });
}

// ── Top 5 productos del mes ──────────────────────────────────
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

// ── Alerta de stock bajo ──────────────────────────────────────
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

// ── Alerta de vencimiento de lote ────────────────────────────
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

// ── Entidad raíz del resumen ──────────────────────────────────
class DashboardResumenEntity {
  final ResumenVentasEntity ventasDia;
  final ResumenVentasEntity ventasSemana;
  final ResumenVentasEntity ventasMes;
  final ResumenVentasEntity ventasAnio;
  final DesgloseTipoVentaEntity desgloseTipoVenta;
  final List<PuntoTendenciaEntity> tendencia7dias;
  final StockTipoEntity stockFresca;
  final StockTipoEntity stockCongelada;
  final List<ProduccionRecienteEntity> produccionReciente;
  final double ingresosMes;
  final double costosMes;
  final double utilidadMes;
  final List<Top5ProductoEntity> top5Productos;
  final List<AlertaStockEntity> alertasStockBajo;
  final List<AlertaVencimientoEntity> alertasVencimiento;

  const DashboardResumenEntity({
    required this.ventasDia,
    this.ventasSemana = const ResumenVentasEntity(cantidad: 0, importe: 0),
    required this.ventasMes,
    this.ventasAnio = const ResumenVentasEntity(cantidad: 0, importe: 0),
    this.desgloseTipoVenta = const DesgloseTipoVentaEntity(),
    this.tendencia7dias = const [],
    this.stockFresca = const StockTipoEntity(),
    this.stockCongelada = const StockTipoEntity(),
    this.produccionReciente = const [],
    required this.ingresosMes,
    required this.costosMes,
    required this.utilidadMes,
    required this.top5Productos,
    required this.alertasStockBajo,
    required this.alertasVencimiento,
  });
}
