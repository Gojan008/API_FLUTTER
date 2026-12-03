import '../entities/cliente_entity.dart';

abstract class ClienteRepository {
  Future<List<ClienteEntity>> listar({String busqueda, bool? estado});
  Future<ClienteEntity> detalle(String numeroDocumento);
  Future<ClienteEntity> crear(Map<String, dynamic> datos);
  Future<ClienteEntity> editar(String numeroDocumento, Map<String, dynamic> datos);
  Future<ClienteEntity> cambiarEstado(String numeroDocumento, bool estado);
  Future<void> eliminar(String numeroDocumento);
}
