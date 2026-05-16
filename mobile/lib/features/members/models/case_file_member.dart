import '../../case_files/models/case_file_role.dart';

/// Miembro asociado a un expediente.
///
/// Origen: `GET /api/case-files/{id}/members/`.
/// Ejemplo:
/// ```json
/// {
///   "id": 31,
///   "user": {
///     "id": 12,
///     "username": "jdoe",
///     "email": "jdoe@example.com"
///   },
///   "role": "admin",
///   "created_at": "2025-04-12T10:00:00Z"
/// }
/// ```
class CaseFileMember {
  CaseFileMember({
    required this.id,
    required this.userId,
    required this.username,
    this.email,
    required this.role,
  });

  final int id;
  final int userId;
  final String username;
  final String? email;
  final CaseFileRole role;

  factory CaseFileMember.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    int? userId;
    String? username;
    String? email;
    if (user is Map<String, dynamic>) {
      userId = user['id'] as int?;
      username = user['username'] as String?;
      email = user['email'] as String?;
    } else {
      userId = json['user_id'] as int?;
      username = json['username'] as String?;
    }
    return CaseFileMember(
      id: json['id'] as int,
      userId: userId ?? 0,
      username: username ?? '',
      email: email,
      role: CaseFileRole.fromString(json['role'] as String?),
    );
  }
}
