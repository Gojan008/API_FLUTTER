import '../../domain/entities/usuario_entity.dart';
import '../../domain/entities/rol_entity.dart';

class UsuarioModel extends UsuarioEntity {
  const UsuarioModel({
    required super.idUsuario,
    required super.idRol,
    required super.nombre,
    required super.apellido,
    required super.correo,
    super.telefono,
    required super.estado,
    required super.rol,
  });

  factory UsuarioModel.fromJson(Map<String, dynamic> j) => UsuarioModel(
        idUsuario:  j['id_usuario'] as int,
        idRol:      j['id_rol'] as int? ?? 0,
        nombre:     j['nombre'] as String,
        apellido:   j['apellido'] as String,
        correo:     j['correo'] as String,
        telefono:   j['telefono'] as String?,
        estado:     j['estado'] as bool? ?? true,
        rol:        j['rol'] as String? ?? '',
      );
}

class RolModel extends RolEntity {
  const RolModel({
    required super.idRol,
    required super.nombreRol,
    required super.estado,
    super.permisos,
  });

  factory RolModel.fromJson(Map<String, dynamic> j) {
    final rawPermisos = j['permisos'] as List<dynamic>? ?? [];
    final permisos = rawPermisos.map((p) {
      final m = p as Map<String, dynamic>;
      return ParPermisoPrivilegio(
        idPermiso:         m['id_permiso'] as int? ?? 0,
        nombrePermiso:     m['permiso'] as String? ?? m['nombre_permiso'] as String? ?? '',
        idPrivilegio:      m['id_privilegio'] as int? ?? 0,
        nombrePrivilegio:  m['privilegio'] as String? ?? m['nombre_privilegio'] as String? ?? '',
      );
    }).toList();

    return RolModel(
      idRol:     j['id_rol'] as int,
      nombreRol: j['nombre_rol'] as String,
      estado:    j['estado'] as bool? ?? true,
      permisos:  permisos,
    );
  }
}

class ParPermisoPrivilegioModel extends ParPermisoPrivilegio {
  const ParPermisoPrivilegioModel({
    required super.idPermiso,
    required super.nombrePermiso,
    required super.idPrivilegio,
    required super.nombrePrivilegio,
  });

  factory ParPermisoPrivilegioModel.fromJson(Map<String, dynamic> j) =>
      ParPermisoPrivilegioModel(
        idPermiso:        j['id_permiso'] as int,
        nombrePermiso:    j['nombre_permiso'] as String,
        idPrivilegio:     j['id_privilegio'] as int,
        nombrePrivilegio: j['nombre_privilegio'] as String,
      );
}
