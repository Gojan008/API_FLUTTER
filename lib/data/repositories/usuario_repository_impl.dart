import '../../core/api_client.dart';
import '../../domain/entities/usuario_entity.dart';
import '../../domain/entities/rol_entity.dart';
import '../../domain/repositories/usuario_repository.dart';
import '../models/usuario_model.dart';

class UsuarioRepositoryImpl implements UsuarioRepository {
  @override
  Future<List<UsuarioEntity>> listar({String busqueda = '', bool? estado}) async {
    var path = '/api/usuarios?busqueda=$busqueda';
    if (estado != null) path += '&estado=$estado';
    final list = await ApiClient.get(path) as List<dynamic>;
    return list.map((e) => UsuarioModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<UsuarioEntity> detalle(int id) async {
    final json = await ApiClient.get('/api/usuarios/$id') as Map<String, dynamic>;
    return UsuarioModel.fromJson(json);
  }

  @override
  Future<UsuarioEntity> crear(Map<String, dynamic> datos) async {
    final json = await ApiClient.post('/api/usuarios', datos) as Map<String, dynamic>;
    return UsuarioModel.fromJson(json);
  }

  @override
  Future<UsuarioEntity> editar(int id, Map<String, dynamic> datos) async {
    final json = await ApiClient.put('/api/usuarios/$id', datos) as Map<String, dynamic>;
    return UsuarioModel.fromJson(json);
  }

  @override
  Future<UsuarioEntity> cambiarEstado(int id, bool estado) async {
    final json = await ApiClient.patch('/api/usuarios/$id/estado', {'estado': estado})
        as Map<String, dynamic>;
    return UsuarioModel.fromJson(json);
  }

  @override
  Future<void> eliminar(int id) async {
    await ApiClient.delete('/api/usuarios/$id');
  }

  @override
  Future<List<RolEntity>> listarRoles() async {
    final list = await ApiClient.get('/api/roles') as List<dynamic>;
    return list.map((e) => RolModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<RolEntity> detalleRol(int id) async {
    final json = await ApiClient.get('/api/roles/$id') as Map<String, dynamic>;
    return RolModel.fromJson(json);
  }

  @override
  Future<List<ParPermisoPrivilegio>> permisosDisponibles() async {
    final list = await ApiClient.get('/api/roles/permisos-disponibles') as List<dynamic>;
    return list
        .map((e) => ParPermisoPrivilegioModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<RolEntity> asignarPermisos(int idRol, List<Map<String, int>> pares) async {
    final json = await ApiClient.put('/api/roles/$idRol/permisos', {'pares': pares})
        as Map<String, dynamic>;
    return RolModel.fromJson(json);
  }
}
