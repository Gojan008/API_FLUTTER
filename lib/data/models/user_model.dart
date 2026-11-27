import '../../domain/entities/user_entity.dart';

/// Modelo de la capa de datos: extiende [UserEntity] y agrega la
/// serializacion JSON (fromJson / toJson).
class UserModel extends UserEntity {
  UserModel({
    super.id,
    required super.name,
    required super.email,
    required super.age,
  });

  /// Crea un [UserModel] a partir del JSON que responde la API.
  /// La API usa MongoDB, por lo que el identificador llega como `_id`
  /// (se acepta tambien `id` por si el backend cambia en el futuro).
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['_id'] ?? json['id'])?.toString(),
      name: (json['name'] ?? '') as String,
      email: (json['email'] ?? '') as String,
      age: json['age'] is int
          ? json['age'] as int
          : int.tryParse('${json['age']}') ?? 0,
    );
  }

  /// Convierte cualquier [UserEntity] (por ejemplo, lo que llega del
  /// provider) en un [UserModel] listo para serializar.
  factory UserModel.fromEntity(UserEntity entity) {
    return UserModel(
      id: entity.id,
      name: entity.name,
      email: entity.email,
      age: entity.age,
    );
  }

  /// Cuerpo JSON para POST y PUT. El `_id` y el `__v` los genera el backend,
  /// por eso no se envian.
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'email': email,
      'age': age,
    };
  }
}
