import '../../../core/utils/date_formatting.dart';
import 'case_file_role.dart';

/// Expediente judicial visible para el usuario autenticado.
///
/// Origen: respuesta JSON de `GET /api/case-files/` y `GET /api/case-files/{id}/`.
/// Estructura esperada (campos opcionales se toleran ausentes):
/// ```json
/// {
///   "id": 7,
///   "code": "EXP-2025-00123",
///   "court": "Juzgado Civil 3",
///   "title": "Demanda Ejecutiva XYZ",
///   "description": "...",
///   "created_at": "2025-04-10T13:22:00Z",
///   "updated_at": "2025-04-12T08:15:00Z",
///   "current_user_role": "owner",
///   "members_count": 3
/// }
/// ```
class CaseFile {
  CaseFile({
    required this.id,
    required this.code,
    this.title,
    this.court,
    this.description,
    this.createdAt,
    this.updatedAt,
    this.currentUserRole = CaseFileRole.unknown,
    this.membersCount,
  });

  final int id;
  final String code;
  final String? title;
  final String? court;
  final String? description;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final CaseFileRole currentUserRole;
  final int? membersCount;

  String get displayTitle => title?.isNotEmpty == true ? title! : code;
  String get createdLabel => DateFormatting.formatDate(createdAt);
  String get updatedLabel => DateFormatting.formatDate(updatedAt);

  factory CaseFile.fromJson(Map<String, dynamic> json) {
    return CaseFile(
      id: json['id'] as int,
      code: (json['code'] ?? json['file_number'] ?? '') as String,
      title: json['title'] as String?,
      court: json['court'] as String?,
      description: json['description'] as String?,
      createdAt: DateFormatting.tryParse(json['created_at'] as String?),
      updatedAt: DateFormatting.tryParse(json['updated_at'] as String?),
      currentUserRole: CaseFileRole.fromString(
        (json['current_user_role'] ?? json['role']) as String?,
      ),
      membersCount: json['members_count'] as int?,
    );
  }

  /// Construye el body para crear/editar. El backend ignora claves que no
  /// reconozca, así que enviamos solo lo no-nulo.
  Map<String, dynamic> toCreateOrUpdateJson() {
    return {
      if (code.isNotEmpty) 'code': code,
      if (title != null) 'title': title,
      if (court != null) 'court': court,
      if (description != null) 'description': description,
    };
  }
}
