/// Entidad de la capa de dominio.
/// No conoce JSON, http ni Flutter: solo define los datos del negocio.
class UserEntity {
  final String? id;
  final String name;
  final String email;
  final int age;

  UserEntity({
    this.id,
    required this.name,
    required this.email,
    required this.age,
  });

  @override
  String toString() {
    return 'UserEntity(id: $id, name: $name, email: $email, age: $age)';
  }
}
