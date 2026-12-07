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
    final path = Uri(
      path: '/api/produccion',
      queryParameters: {
        'busqueda': busqueda,
        if (estado != null && estado.isNotEmpty) 'estado': estado,
      },
    ).toString();
    final response = await ApiClient.get(path);
    if (response is! List) {
      throw const FormatException(
        'La API de producción no devolvió una lista de órdenes.',
      );
    }

    return response.indexed.map((entry) {
      final (index, item) = entry;
      if (item is! Map<String, dynamic>) {
        throw FormatException(
          'La orden de producción en la posición $index no es un objeto JSON.',
        );
      }
      return ProduccionModel.fromJson(item);
    }).toList();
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
