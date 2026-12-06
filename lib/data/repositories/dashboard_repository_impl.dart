import '../../core/api_client.dart';
import '../../domain/entities/dashboard_entity.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../models/dashboard_model.dart';

double _d(dynamic v) => double.tryParse('$v') ?? 0.0;
int _i(dynamic v) => int.tryParse('$v') ?? 0;

class DashboardRepositoryImpl implements DashboardRepository {
  @override
  Future<DashboardResumenEntity> resumen() async {
    final json =
        await ApiClient.get('/api/dashboard/resumen') as Map<String, dynamic>;
    return DashboardResumenModel.fromJson(json);
  }

  @override
  Future<ReporteVentasRango> ventasPorRango(String desde, String hasta) async {
    final json = await ApiClient.get(
      '/api/dashboard/ventas?desde=$desde&hasta=$hasta',
    ) as Map<String, dynamic>;

    final raw = ReporteVentasModel.fromJson(json);
    final t = json['totales'] as Map<String, dynamic>? ?? {};

    return ReporteVentasRango(
      desde: raw.desde,
      hasta: raw.hasta,
      agrupacion: raw.agrupacion,
      periodos: raw.periodos
          .map(
            (p) => ReportePeriodo(
              periodo: p.periodo,
              cantidadVentas: p.cantidadVentas,
              ventasDetal: p.ventasDetal,
              ventasMayorista: p.ventasMayorista,
              importeTotal: p.importeTotal,
            ),
          )
          .toList(),
      totales: ReporteTotales(
        totalVentas: _i(t['total_ventas']),
        totalImporte: _d(t['total_importe']),
        totalDetal: _i(t['total_detal']),
        totalMayorista: _i(t['total_mayorista']),
      ),
    );
  }
}
