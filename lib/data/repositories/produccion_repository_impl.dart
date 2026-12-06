import '../../core/api_client.dart';
import '../../domain/entities/produccion_entity.dart';
import '../../domain/repositories/produccion_repository.dart';
import '../models/produccion_model.dart';

class ProduccionRepositoryImpl implements ProduccionRepository {
  @override
  Future<List<ProduccionEntity>> listar({
    String busqueda = '',
    String? estado,
  }) async {
    var path = '/api/produccion?busqueda=$busqueda';
    if (estado != null && estado.isNotEmpty) path += '&estado=$estado';
    final list = await ApiClient.get(path) as List<dynamic>;
    return list
        .map((e) => ProduccionModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<ProduccionEntity> detalle(int id) async {
    final json =
        await ApiClient.get('/api/produccion/$id') as Map<String, dynamic>;
    return ProduccionModel.fromJson(json);
  }

  @override
  Future<ProduccionEntity> iniciar(Map<String, dynamic> datos) async {
    final json =
        await ApiClient.post('/api/produccion', datos) as Map<String, dynamic>;
    return ProduccionModel.fromJson(json);
  }

  @override
  Future<ProduccionEntity> editar(int id, Map<String, dynamic> datos) async {
    final json = await ApiClient.patch(
      '/api/produccion/$id',
      datos,
    ) as Map<String, dynamic>;
    return ProduccionModel.fromJson(json);
  }

  @override
  Future<ProduccionEntity> registrarDetalles(
    int id,
    Map<String, dynamic> datos,
  ) async {
    final json = await ApiClient.post(
      '/api/produccion/$id/detalles',
      datos,
    ) as Map<String, dynamic>;
    return ProduccionModel.fromJson(json);
  }

  @override
  Future<ProduccionEntity> finalizar(int id, Map<String, dynamic> datos) async {
    final json = await ApiClient.patch(
      '/api/produccion/$id/finalizar',
      datos,
    ) as Map<String, dynamic>;
    return ProduccionModel.fromJson(json);
  }

  @override
  Future<ProduccionEntity> anular(int id) async {
    final json = await ApiClient.patch(
      '/api/produccion/$id/anular',
      {},
    ) as Map<String, dynamic>;
    return ProduccionModel.fromJson(json);
  }
}
