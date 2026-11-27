import '../entities/auth_entity.dart';

abstract class AuthRepository {
  Future<AuthEntity> login(String correo, String contrasenia);
  Future<AuthEntity> me();
}
