import '../../domain/entities/cliente_entity.dart';

class ClienteModel extends ClienteEntity {
  const ClienteModel({
    required super.numeroDocumento,
    required super.tipoDocumento,
    required super.nombreCliente,
    super.telefono,
    super.correo,
    super.direccion,
    super.idMunicipio,
    super.nombreMunicipio,
    super.nombreDepartamento,
    required super.estado,
  });

  factory ClienteModel.fromJson(Map<String, dynamic> j) => ClienteModel(
        numeroDocumento:    j['numero_documento'] as String,
        tipoDocumento:      j['tipo_documento'] as String,
        nombreCliente:      j['nombre_cliente'] as String,
        telefono:           j['telefono'] as String?,
        correo:             j['correo'] as String?,
        direccion:          j['direccion'] as String?,
        idMunicipio:        j['id_municipio'] as int?,
        nombreMunicipio:    j['nombre_municipio'] as String?,
        nombreDepartamento: j['nombre_departamento'] as String?,
        estado:             j['estado'] as bool? ?? true,
      );
}
