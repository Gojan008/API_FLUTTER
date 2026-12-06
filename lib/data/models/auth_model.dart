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
    final data = _asObject(json['data'], 'data') ?? json;
    final rawUser =
        data['usuario'] ?? data['user'] ?? json['usuario'] ?? json['user'];
    final user = _asObject(rawUser, 'usuario') ?? data;

    final token = _requiredString(
      data['token'] ??
          data['access_token'] ??
          data['accessToken'] ??
          json['token'] ??
          json['access_token'] ??
          json['accessToken'],
      'token',
    );
    final idUsuario = _requiredInt(
      user['id_usuario'] ??
          user['idUsuario'] ??
          user['user_id'] ??
          user['userId'] ??
          user['id'],
      'id del usuario',
    );
    final nombre = _requiredString(
      user['nombre'] ?? user['name'],
      'nombre del usuario',
    );
    final correo = _requiredString(
      user['correo'] ?? user['email'],
      'correo del usuario',
    );
    final roleValue = user['rol'] ?? user['role'];
    final roleMap = roleValue is Map ? _asObject(roleValue, 'rol') : null;
    final rol =
        _optionalString(
          roleValue is String
              ? roleValue
              : roleMap?['nombre_rol'] ??
                    roleMap?['nombre'] ??
                    roleMap?['name'],
        ) ??
        '';

    return AuthModel(
      token: token,
      idUsuario: idUsuario,
      nombre: nombre,
      apellido:
          _optionalString(
            user['apellido'] ?? user['last_name'] ?? user['surname'],
          ) ??
          '',
      correo: correo,
      telefono: _optionalString(user['telefono'] ?? user['phone']),
      fotoUrl: _optionalString(
        user['foto_url'] ?? user['photo_url'] ?? user['avatar'],
      ),
      rol: rol,
      permisos: _readPermissions(user['permisos'] ?? user['permissions']),
    );
  }

  static Map<String, dynamic>? _asObject(Object? value, String field) {
    if (value == null) return null;
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, value) => MapEntry(key.toString(), value));
    }
    throw FormatException('El campo "$field" debe ser un objeto JSON.');
  }

  static String _requiredString(Object? value, String field) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    throw FormatException('El backend no devolvió $field válido.');
  }

  static int _requiredInt(Object? value, String field) {
    if (value is int) return value;
    if (value is num && value.isFinite && value == value.roundToDouble()) {
      return value.toInt();
    }
    if (value is String) {
      final parsed = int.tryParse(value.trim());
      if (parsed != null) return parsed;
    }
    throw FormatException('El backend no devolvió un $field válido.');
  }

  static String? _optionalString(Object? value) {
    if (value is String) return value.trim().isEmpty ? null : value.trim();
    if (value is num) return value.toString();
    return null;
  }

  static List<PermisoEntity> _readPermissions(Object? value) {
    if (value == null) return const [];
    if (value is! List) {
      throw const FormatException('El campo "permisos" debe ser una lista.');
    }

    final permisos = <PermisoEntity>[];
    for (final item in value) {
      final permiso = _asObject(item, 'permisos[]');
      if (permiso == null) continue;

      final nombre = _optionalString(
        permiso['permiso'] ?? permiso['permission'],
      );
      final privilegio = _optionalString(
        permiso['privilegio'] ?? permiso['privilege'],
      );
      if (nombre == null || privilegio == null) continue;
      permisos.add(PermisoEntity(permiso: nombre, privilegio: privilegio));
    }
    return permisos;
  }
}
