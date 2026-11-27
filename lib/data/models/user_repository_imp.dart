import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/user_repository.dart';
import 'user_model.dart';

/// Implementacion de [UserRepository] usando el paquete http.
///
/// Formas de respuesta verificadas contra la API real (node-api-1h5r):
///  * GET    /api/users     -> 200 con la lista directamente: [{_id, name, age, email, __v}]
///  * POST   /api/users     -> 200 con el objeto creado (incluye _id)
///  * PUT    /api/users/:id -> 200 con {acknowledged, modifiedCount, ...}
///                             OJO: no devuelve el objeto editado.
///  * DELETE /api/users/:id -> 200 con {acknowledged, deletedCount}
class UserRepositoryImpl implements UserRepository {
  static const String _baseUrl = 'https://node-api-1h5r.onrender.com/api/users';

  final http.Client client;

  /// El client es opcional para poder inyectar uno de prueba en los tests.
  UserRepositoryImpl({http.Client? client}) : client = client ?? http.Client();

  @override
  Future<List<UserEntity>> getUsers() async {
    final response = await client.get(Uri.parse(_baseUrl));

    if (response.statusCode != 200) {
      throw Exception('Error al listar usuarios (HTTP ${response.statusCode})');
    }

    // La API responde con la lista directamente, sin envolverla en {data: [...]}.
    final List<dynamic> data = json.decode(response.body) as List<dynamic>;

    return data
        .map((item) => UserModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<UserEntity> createUser(UserEntity user) async {
    final response = await client.post(
      Uri.parse(_baseUrl),
      headers: const {'Content-Type': 'application/json'},
      body: json.encode(UserModel.fromEntity(user).toJson()),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(
          'Error al crear usuario (HTTP ${response.statusCode})');
    }

    // La API responde con el objeto creado, incluido su _id.
    final Map<String, dynamic> data =
        json.decode(response.body) as Map<String, dynamic>;

    return UserModel.fromJson(data);
  }

  @override
  Future<UserEntity> updateUser(UserEntity user) async {
    if (user.id == null || user.id!.isEmpty) {
      throw Exception('No se puede actualizar un usuario sin id');
    }

    final response = await client.put(
      Uri.parse('$_baseUrl/${user.id}'),
      headers: const {'Content-Type': 'application/json'},
      body: json.encode(UserModel.fromEntity(user).toJson()),
    );

    if (response.statusCode != 200) {
      throw Exception(
          'Error al actualizar usuario (HTTP ${response.statusCode})');
    }

    // La API responde con el resultado de Mongo ({acknowledged, modifiedCount}),
    // no con el objeto editado. Los datos ya quedaron guardados, asi que
    // devolvemos la misma entidad que enviamos.
    return user;
  }

  @override
  Future<void> deleteUser(String id) async {
    final response = await client.delete(Uri.parse('$_baseUrl/$id'));

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception(
          'Error al eliminar usuario (HTTP ${response.statusCode})');
    }
  }
}
