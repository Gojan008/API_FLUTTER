import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api_client.dart';
import '../../domain/entities/auth_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../models/auth_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  @override
  Future<AuthEntity> login(String correo, String contrasenia) async {
    final response = await ApiClient.post('/api/auth/login', {
      'correo': correo,
      'contrasenia': contrasenia,
    });
    final json = _responseObject(response);

    final auth = AuthModel.fromJson(json);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('jwt_token', auth.token);
    return auth;
  }

  @override
  Future<AuthEntity> me() async {
    final json = await ApiClient.get('/api/auth/me') as Map<String, dynamic>;
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token') ?? '';
    return AuthModel.fromJson({'token': token, 'usuario': json});
  }

  Map<String, dynamic> _responseObject(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, value) => MapEntry(key.toString(), value));
    }
    throw const FormatException(
      'Respuesta de login inválida: el backend debe devolver un objeto JSON.',
    );
  }

  @override
  Future<AuthEntity> getPerfil() async {
    final json = await ApiClient.get('/api/perfil') as Map<String, dynamic>;
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token') ?? '';
    return AuthModel.fromJson({'token': token, 'usuario': json});
  }

  @override
  Future<AuthEntity> actualizarPerfil(Map<String, dynamic> datos) async {
    final json =
        await ApiClient.put('/api/perfil', datos) as Map<String, dynamic>;
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token') ?? '';
    return AuthModel.fromJson({'token': token, 'usuario': json});
  }

  @override
  Future<Map<String, dynamic>> recuperarClave(String correo) async {
    final json = await ApiClient.post('/api/auth/recuperar-clave', {
      'correo': correo.toLowerCase().trim(),
    }) as Map<String, dynamic>;
    return json;
  }

  @override
  Future<Map<String, dynamic>> validarToken(
    String correo,
    String codigo,
  ) async {
    final json = await ApiClient.post('/api/auth/validar-token', {
      'correo': correo.toLowerCase().trim(),
      'codigo': codigo.trim(),
    }) as Map<String, dynamic>;
    return json;
  }

  @override
  Future<String> cambiarClave({
    required String correo,
    required String codigo,
    required String nuevaContrasenia,
    required String confirmarContrasenia,
  }) async {
    final json = await ApiClient.post('/api/auth/cambiar-clave', {
      'correo': correo.toLowerCase().trim(),
      'codigo': codigo.trim(),
      'nueva_contrasena': nuevaContrasenia,
      'confirmarContrasenia': confirmarContrasenia,
    }) as Map<String, dynamic>;
    return (json['mensaje'] ?? 'Contraseña actualizada correctamente.')
        .toString();
  }
}
