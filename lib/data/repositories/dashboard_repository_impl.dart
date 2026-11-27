import '../../core/api_client.dart';
import '../../domain/entities/dashboard_entity.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../models/dashboard_model.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  @override
  Future<DashboardResumenEntity> resumen() async {
    final json = await ApiClient.get('/api/dashboard/resumen') as Map<String, dynamic>;
    return DashboardResumenModel.fromJson(json);
  }

  @override
  Future<Map<String, dynamic>> ventasPorRango(String desde, String hasta) async {
    return await ApiClient.get('/api/dashboard/ventas?desde=$desde&hasta=$hasta')
        as Map<String, dynamic>;
  }
}
