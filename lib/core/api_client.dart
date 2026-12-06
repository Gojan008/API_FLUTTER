import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Cliente HTTP centralizado para la API REST.
/// - UNA constante baseUrl resuelta en este orden de prioridad:
///     1. Valor compilado con `--dart-define=API_URL=https://...onrender.com`
///     2. Fallback a la API de Render.
/// - Para apuntar a Render sin recompilar: pasa `--dart-define=API_URL=URL`
///   en el comando de build/run, o cambia el literal del `defaultValue`.
/// - Adjunta `Authorization: Bearer token` si el token existe.
/// - En 401 borra el token y llama [onUnauthorized] (redirige a Login).
/// - Lanza [ApiException] con el mensaje del JSON `{"error": "..."}` en 4xx/5xx.
class ApiClient {
  /// URL base del backend.
  /// Produccion Render: `flutter build web --dart-define=API_URL=https://SERVICIO.onrender.com`
  static const String baseUrl =
      String.fromEnvironment(
        'API_URL',
        defaultValue: 'https://api-flutter-d84i.onrender.com',
      );

  static const Set<String> _publicAuthPaths = {
    '/api/auth/login',
    '/api/auth/recuperar-clave',
    '/api/auth/validar-token',
    '/api/auth/cambiar-clave',
  };

  /// Callback que el MaterialApp registra para redirigir a Login en 401.
  static void Function()? onUnauthorized;

  static Future<http.Response> _send(
    Future<http.Response> Function() request,
  ) async {
    try {
      return await request().timeout(const Duration(seconds: 20));
    } on http.ClientException catch (error, stackTrace) {
      debugPrint('ApiClient request failed: $error\n$stackTrace');
      throw ApiException(
        'No se pudo conectar con el servidor. Verifica tu conexión e inténtalo de nuevo. Detalle: ${error.message}',
        0,
      );
    } on TimeoutException catch (error, stackTrace) {
      debugPrint('ApiClient request timed out: $error\n$stackTrace');
      throw ApiException(
        'El servidor no respondió a tiempo. Detalle: $error',
        0,
      );
    }
  }

  static Future<String?> _token() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('jwt_token');
  }

  static Future<Map<String, String>> _headers(String path) async {
    final token = _publicAuthPaths.contains(path) ? null : await _token();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static void _handleStatus(http.Response res) {
    if (res.statusCode == 401 && res.request?.url.path != '/api/auth/login') {
      _clearToken();
      onUnauthorized?.call();
      throw ApiException('Sesión expirada. Inicia sesión de nuevo.', 401);
    }
    if (res.statusCode >= 400) {
      String msg = 'Error ${res.statusCode}';
      try {
        final body = json.decode(res.body) as Map<String, dynamic>;
        msg = (body['error'] ?? body['message'] ?? msg).toString();
      } catch (error, stackTrace) {
        debugPrint('ApiClient error response was not JSON: $error\n$stackTrace');
        final body = res.body.trim();
        if (body.isNotEmpty) {
          final detail = body.length > 300 ? '${body.substring(0, 300)}…' : body;
          msg = 'Error ${res.statusCode}: $detail';
        }
      }
      throw ApiException(msg, res.statusCode);
    }
  }

  static Future<void> _clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
  }

  static Future<dynamic> get(String path) async {
    final headers = await _headers(path);
    final res = await _send(
      () => http.get(Uri.parse('$baseUrl$path'), headers: headers),
    );
    if (kDebugMode) debugPrint('GET $path -> ${res.statusCode}');
    _handleStatus(res);
    return json.decode(res.body);
  }

  static Future<dynamic> post(String path, Map<String, dynamic> body) async {
    final headers = await _headers(path);
    final res = await _send(
      () => http.post(
        Uri.parse('$baseUrl$path'),
        headers: headers,
        body: json.encode(body),
      ),
    );
    if (kDebugMode) debugPrint('POST $path -> ${res.statusCode}');
    _handleStatus(res);
    return json.decode(res.body);
  }

  static Future<dynamic> put(String path, Map<String, dynamic> body) async {
    final headers = await _headers(path);
    final res = await _send(
      () => http.put(
        Uri.parse('$baseUrl$path'),
        headers: headers,
        body: json.encode(body),
      ),
    );
    if (kDebugMode) debugPrint('PUT $path -> ${res.statusCode}');
    _handleStatus(res);
    return json.decode(res.body);
  }

  static Future<dynamic> patch(String path, Map<String, dynamic> body) async {
    final headers = await _headers(path);
    final res = await _send(
      () => http.patch(
        Uri.parse('$baseUrl$path'),
        headers: headers,
        body: json.encode(body),
      ),
    );
    if (kDebugMode) debugPrint('PATCH $path -> ${res.statusCode}');
    _handleStatus(res);
    return json.decode(res.body);
  }

  static Future<void> delete(String path) async {
    final headers = await _headers(path);
    final res = await _send(
      () => http.delete(Uri.parse('$baseUrl$path'), headers: headers),
    );
    if (kDebugMode) debugPrint('DELETE $path -> ${res.statusCode}');
    _handleStatus(res);
  }
}

/// Excepción tipada de la API con código HTTP y mensaje en español.
class ApiException implements Exception {
  final String message;
  final int statusCode;
  const ApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}
