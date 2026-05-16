/// Usuario autenticado.
///
/// Origen: respuesta JSON del endpoint `GET /api/auth/me/`.
/// Ejemplo:
/// ```json
/// {
///   "id": 12,
///   "username": "jdoe",
///   "email": "jdoe@example.com",
///   "first_name": "Juan",
///   "last_name": "Doe"
/// }
/// ```
class AuthUser {
  AuthUser({
    required this.id,
    required this.username,
    this.email,
    this.firstName,
    this.lastName,
  });

  final int id;
  final String username;
  final String? email;
  final String? firstName;
  final String? lastName;

  String get displayName {
    final parts = [firstName, lastName].whereType<String>().where((s) => s.isNotEmpty);
    if (parts.isNotEmpty) return parts.join(' ');
    return username;
  }

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id'] as int,
      username: json['username'] as String,
      email: json['email'] as String?,
      firstName: json['first_name'] as String?,
      lastName: json['last_name'] as String?,
    );
  }
}
