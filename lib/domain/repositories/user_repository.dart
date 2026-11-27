import '../entities/user_entity.dart';

/// Contrato (capa de dominio) que la capa de datos debe implementar.
/// La presentacion solo depende de esta abstraccion, nunca de http.
abstract class UserRepository {
  Future<List<UserEntity>> getUsers();

  Future<UserEntity> createUser(UserEntity user);

  Future<UserEntity> updateUser(UserEntity user);

  /// Firma unificada y acordada: recibe el id como [String] y no devuelve nada.
  /// Asi coincide con la implementacion (user_repository_imp.dart) y con el
  /// provider, que llama repository.deleteUser(id).
  Future<void> deleteUser(String id);
}
