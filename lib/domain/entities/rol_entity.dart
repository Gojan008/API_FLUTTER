class RolEntity {
  final int idRol;
  final String nombreRol;
  final bool estado;
  final List<ParPermisoPrivilegio> permisos;

  const RolEntity({
    required this.idRol,
    required this.nombreRol,
    required this.estado,
    this.permisos = const [],
  });
}

class ParPermisoPrivilegio {
  final int idPermiso;
  final String nombrePermiso;
  final int idPrivilegio;
  final String nombrePrivilegio;

  const ParPermisoPrivilegio({
    required this.idPermiso,
    required this.nombrePermiso,
    required this.idPrivilegio,
    required this.nombrePrivilegio,
  });
}
