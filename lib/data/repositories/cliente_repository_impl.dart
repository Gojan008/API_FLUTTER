import '../../core/api_client.dart';
import '../../domain/entities/cliente_entity.dart';
import '../../domain/repositories/cliente_repository.dart';
import '../models/cliente_model.dart';

class ClienteRepositoryImpl implements ClienteRepository {
  @override
  Future<List<ClienteEntity>> listar({String busqueda = '', bool? estado}) async {
    var path = '/api/clientes?busqueda=$busqueda';
    if (estado != null) path += '&estado=$estado';
    final list = await ApiClient.get(path) as List<dynamic>;
    return list.map((e) => ClienteModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<ClienteEntity> detalle(String numeroDocumento) async {
    final json = await ApiClient.get('/api/clientes/$numeroDocumento') as Map<String, dynamic>;
    return ClienteModel.fromJson(json);
  }

  @override
  Future<ClienteEntity> crear(Map<String, dynamic> datos) async {
    final json = await ApiClient.post('/api/clientes', datos) as Map<String, dynamic>;
    return ClienteModel.fromJson(json);
  }

  @override
  Future<ClienteEntity> editar(String numeroDocumento, Map<String, dynamic> datos) async {
    final json = await ApiClient.put('/api/clientes/$numeroDocumento', datos)
        as Map<String, dynamic>;
    return ClienteModel.fromJson(json);
  }

  @override
  Future<ClienteEntity> cambiarEstado(String numeroDocumento, bool estado) async {
    final json = await ApiClient.patch(
      '/api/clientes/$numeroDocumento/estado',
      {'estado': estado},
    ) as Map<String, dynamic>;
    return ClienteModel.fromJson(json);
  }

  @override
  Future<void> eliminar(String numeroDocumento) async {
    await ApiClient.delete('/api/clientes/$numeroDocumento');
  }
}
