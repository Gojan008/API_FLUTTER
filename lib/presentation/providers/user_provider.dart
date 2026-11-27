import 'package:flutter/foundation.dart';

import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/user_repository.dart';

/// Estado global de usuarios (ChangeNotifier gestionado con provider).
/// Solo depende de la abstraccion [UserRepository], no de la implementacion
/// concreta: por eso los tests pueden inyectar un repositorio falso.
class UserProvider extends ChangeNotifier {
  final UserRepository repository;

  UserProvider(this.repository);

  List<UserEntity> users = [];
  bool isLoading = false;

  /// Ultimo error ocurrido (red, API, CORS en Chrome, etc.).
  String? lastError;

  Future<void> loadUsers() async {
    isLoading = true;
    lastError = null;
    notifyListeners();

    try {
      users = await repository.getUsers();
    } catch (e) {
      lastError = e.toString();
      if (kDebugMode) debugPrint('loadUsers -> $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Crea un usuario. Devuelve true si la operacion fue exitosa.
  Future<bool> addUser(UserEntity user) async {
    lastError = null;
    try {
      final UserEntity created = await repository.createUser(user);
      users.add(created);
      notifyListeners();
      return true;
    } catch (e) {
      lastError = e.toString();
      if (kDebugMode) debugPrint('addUser -> $e');
      notifyListeners();
      return false;
    }
  }

  /// Edita un usuario existente. Devuelve true si la operacion fue exitosa.
  Future<bool> updateExistingUser(UserEntity user) async {
    lastError = null;
    try {
      await repository.updateUser(user);

      final int index = users.indexWhere((u) => u.id == user.id);
      if (index != -1) {
        users[index] = user;
      }
      notifyListeners();
      return true;
    } catch (e) {
      lastError = e.toString();
      if (kDebugMode) debugPrint('updateExistingUser -> $e');
      notifyListeners();
      return false;
    }
  }

  /// Elimina un usuario por su id.
  /// Firma unificada: deleteUser(String id), igual que en el contrato.
  Future<bool> deleteUser(String id) async {
    lastError = null;
    try {
      await repository.deleteUser(id);
      users.removeWhere((u) => u.id == id);
      notifyListeners();
      return true;
    } catch (e) {
      lastError = e.toString();
      if (kDebugMode) debugPrint('deleteUser -> $e');
      notifyListeners();
      return false;
    }
  }
}
