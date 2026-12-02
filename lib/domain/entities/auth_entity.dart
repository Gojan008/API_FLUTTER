/// Par permiso/privilegio que llega en el JWT.
class PermisoEntity {
  final String permiso;
  final String privilegio;
  const PermisoEntity({required this.permiso, required this.privilegio});
}

/// Datos del usuario autenticado y su token.
class AuthEntity {
  final String token;
  final int idUsuario;
  final String nombre;
  final String apellido;
  final String correo;
  final String? telefono;
  final String? fotoUrl;
  final String rol;
  final List<PermisoEntity> permisos;

  const AuthEntity({
    required this.token,
    required this.idUsuario,
    required this.nombre,
    required this.apellido,
    required this.correo,
    this.telefono,
    this.fotoUrl,
    required this.rol,
    required this.permisos,
  });

  String get nombreCompleto => '$nombre $apellido';

  /// Verifica si el usuario tiene el par [permiso]/[privilegio].
  bool puede(String permiso, String privilegio) =>
      permisos.any((p) => p.permiso == permiso && p.privilegio == privilegio);
}
