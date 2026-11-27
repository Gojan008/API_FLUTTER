import '../entities/dashboard_entity.dart';

abstract class DashboardRepository {
  Future<DashboardResumenEntity> resumen();
  Future<Map<String, dynamic>> ventasPorRango(String desde, String hasta);
}
