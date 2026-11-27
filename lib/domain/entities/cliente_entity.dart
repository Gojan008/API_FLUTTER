class ClienteEntity {
  final String numeroDocumento;
  final String tipoDocumento;  // CC | CE | NIT | PAS
  final String nombreCliente;
  final String? telefono;
  final String? correo;
  final String? direccion;
  final int? idMunicipio;
  final String? nombreMunicipio;
  final String? nombreDepartamento;
  final bool estado;

  const ClienteEntity({
    required this.numeroDocumento,
    required this.tipoDocumento,
    required this.nombreCliente,
    this.telefono,
    this.correo,
    this.direccion,
    this.idMunicipio,
    this.nombreMunicipio,
    this.nombreDepartamento,
    required this.estado,
  });
}
