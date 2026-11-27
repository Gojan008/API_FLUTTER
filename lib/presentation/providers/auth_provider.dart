import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/auth_entity.dart';
import '../../domain/repositories/auth_repository.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  final AuthRepository repository;

  AuthProvider(this.repository);

  AuthStatus _status = AuthStatus.unknown;
  AuthStatus get status => _status;

  AuthEntity? _auth;
  AuthEntity? get auth => _auth;

  bool get isAuthenticated => _status == AuthStatus.authenticated;

  String? _error;
  String? get error => _error;

  bool _loading = false;
  bool get loading => _loading;

  /// Verifica si hay token guardado y lo refresca con /me.
  Future<void> checkSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    if (token == null || token.isEmpty) {
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }
    try {
      _auth = await repository.me();
      _status = AuthStatus.authenticated;
    } catch (_) {
      _status = AuthStatus.unauthenticated;
      await _clearToken();
    }
    notifyListeners();
  }

  Future<bool> login(String correo, String contrasenia) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _auth = await repository.login(correo, contrasenia);
      _status = AuthStatus.authenticated;
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _status = AuthStatus.unauthenticated;
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _clearToken();
    _auth = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  /// Verifica si el usuario puede realizar [privilegio] en [permiso].
  bool puede(String permiso, String privilegio) =>
      _auth?.puede(permiso, privilegio) ?? false;

  Future<void> _clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
  }
}
