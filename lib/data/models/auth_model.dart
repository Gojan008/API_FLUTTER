import '../../domain/entities/auth_entity.dart';

class AuthModel extends AuthEntity {
  const AuthModel({
    required super.token,
    required super.idUsuario,
    required super.nombre,
    required super.apellido,
    required super.correo,
    super.telefono,
    super.fotoUrl,
    required super.rol,
    required super.permisos,
  });

  factory AuthModel.fromJson(Map<String, dynamic> json) {
    final usuario = json['usuario'] as Map<String, dynamic>? ?? json;
    final rawPermisos = usuario['permisos'] as List<dynamic>? ?? [];
    final permisos = rawPermisos
        .map(
          (p) => PermisoEntity(
            permiso: (p as Map<String, dynamic>)['permiso'] as String,
            privilegio: p['privilegio'] as String,
          ),
        )
        .toList();

    return AuthModel(
      token: json['token'] as String? ?? '',
      idUsuario: usuario['id_usuario'] as int,
      nombre: usuario['nombre'] as String,
      apellido: usuario['apellido'] as String,
      correo: usuario['correo'] as String,
      telefono: usuario['telefono'] as String?,
      fotoUrl: usuario['foto_url'] as String?,
      rol: usuario['rol'] as String? ?? '',
      permisos: permisos,
    );
  }
}
