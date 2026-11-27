class UsuarioEntity {
  final int idUsuario;
  final int idRol;
  final String nombre;
  final String apellido;
  final String correo;
  final String? telefono;
  final bool estado;
  final String rol;

  const UsuarioEntity({
    required this.idUsuario,
    required this.idRol,
    required this.nombre,
    required this.apellido,
    required this.correo,
    this.telefono,
    required this.estado,
    required this.rol,
  });

  String get nombreCompleto => '$nombre $apellido';
}
