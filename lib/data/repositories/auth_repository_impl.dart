import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api_client.dart';
import '../../domain/entities/auth_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../models/auth_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  @override
  Future<AuthEntity> login(String correo, String contrasenia) async {
    final json = await ApiClient.post('/api/auth/login', {
      'correo': correo,
      'contrasenia': contrasenia,
    }) as Map<String, dynamic>;

    final auth = AuthModel.fromJson(json);

    // Persistir token
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('jwt_token', auth.token);

    return auth;
  }

  @override
  Future<AuthEntity> me() async {
    final json = await ApiClient.get('/api/auth/me') as Map<String, dynamic>;
    // /me no devuelve token, armamos el payload con el token almacenado
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token') ?? '';
    return AuthModel.fromJson({'token': token, 'usuario': json});
  }
}
