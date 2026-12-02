import '../entities/auth_entity.dart';

abstract class AuthRepository {
  Future<AuthEntity> login(String correo, String contrasenia);
  Future<AuthEntity> me();

  Future<Map<String, dynamic>> recuperarClave(String correo);
  Future<Map<String, dynamic>> validarToken(String correo, String codigo);
  Future<String> cambiarClave({
    required String correo,
    required String codigo,
    required String nuevaContrasenia,
    required String confirmarContrasenia,
  });
}
