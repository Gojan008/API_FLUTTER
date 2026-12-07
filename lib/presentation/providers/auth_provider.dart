import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api_client.dart';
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

  /// Alias legible para el login UI — mismo valor que [error].
  String? get errorMessage => _error;

  bool _loading = false;
  bool get loading => _loading;

  bool _loadingPerfil = false;
  bool get loadingPerfil => _loadingPerfil;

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
      return true;
    } catch (e, stackTrace) {
      debugPrint('AuthProvider.login failed: $e\n$stackTrace');
      _error = e is ApiException
          ? e.message
          : e is FormatException
          ? 'Error interno al iniciar sesión: ${e.message}\n${_firstStackLines(stackTrace)}'
          : 'Error interno al iniciar sesión: $e\n${_firstStackLines(stackTrace)}';
      _status = AuthStatus.unauthenticated;
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  String _firstStackLines(StackTrace stackTrace) =>
      stackTrace.toString().split('\n').take(3).join('\n');

  Future<void> logout() async {
    try {
      await _clearToken();
    } catch (e, stackTrace) {
      debugPrint('AuthProvider.logout could not clear token: $e\n$stackTrace');
    } finally {
      _auth = null;
      _status = AuthStatus.unauthenticated;
      _loading = false;
      _loadingPerfil = false;
      _error = null;
      notifyListeners();
    }
  }

  /// Recarga el perfil desde /api/perfil y actualiza el estado global.
  Future<void> recargarPerfil() async {
    try {
      _auth = await repository.getPerfil();
      notifyListeners();
    } catch (e) {
      if (kDebugMode) debugPrint('recargarPerfil -> $e');
    }
  }

  /// Actualiza nombre, apellido, teléfono o foto_url.
  Future<bool> actualizarPerfil(Map<String, dynamic> datos) async {
    _loadingPerfil = true;
    _error = null;
    notifyListeners();
    try {
      _auth = await repository.actualizarPerfil(datos);
      _loadingPerfil = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _loadingPerfil = false;
      notifyListeners();
      return false;
    }
  }

  /// Verifica si el usuario puede realizar [privilegio] en [permiso].
  bool puede(String permiso, String privilegio) =>
      _auth?.puede(permiso, privilegio) ?? false;

  Future<void> _clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
  }
}
