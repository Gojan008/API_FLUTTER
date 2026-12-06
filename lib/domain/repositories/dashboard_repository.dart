import '../entities/dashboard_entity.dart';

// ── Tipos para el reporte de ventas por rango ────────────────
class ReportePeriodo {
  final String periodo;
  final int cantidadVentas;
  final int ventasDetal;
  final int ventasMayorista;
  final double importeTotal;

  const ReportePeriodo({
    required this.periodo,
    required this.cantidadVentas,
    required this.ventasDetal,
    required this.ventasMayorista,
    required this.importeTotal,
  });
}

class ReporteTotales {
  final int totalVentas;
  final double totalImporte;
  final int totalDetal;
  final int totalMayorista;

  const ReporteTotales({
    required this.totalVentas,
    required this.totalImporte,
    required this.totalDetal,
    required this.totalMayorista,
  });
}

class ReporteVentasRango {
  final String desde;
  final String hasta;
  final String agrupacion;
  final List<ReportePeriodo> periodos;
  final ReporteTotales totales;

  const ReporteVentasRango({
    required this.desde,
    required this.hasta,
    required this.agrupacion,
    required this.periodos,
    required this.totales,
  });
}

// ── Repositorio abstracto ────────────────────────────────────
abstract class DashboardRepository {
  Future<DashboardResumenEntity> resumen();
  Future<ReporteVentasRango> ventasPorRango(String desde, String hasta);
}
