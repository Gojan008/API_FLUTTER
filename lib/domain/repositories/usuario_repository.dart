import '../entities/usuario_entity.dart';
import '../entities/rol_entity.dart';

abstract class UsuarioRepository {
  Future<List<UsuarioEntity>> listar({String busqueda, bool? estado});
  Future<UsuarioEntity> detalle(int id);
  Future<UsuarioEntity> crear(Map<String, dynamic> datos);
  Future<UsuarioEntity> editar(int id, Map<String, dynamic> datos);
  Future<UsuarioEntity> cambiarEstado(int id, bool estado);
  Future<void> eliminar(int id);

  Future<List<RolEntity>> listarRoles();
  Future<RolEntity> detalleRol(int id);
  Future<List<ParPermisoPrivilegio>> permisosDisponibles();
  Future<RolEntity> asignarPermisos(int idRol, List<Map<String, int>> pares);
}
