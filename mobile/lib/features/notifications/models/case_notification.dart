import '../../../core/utils/date_formatting.dart';

/// Notificación judicial obtenida por scraping y persistida en el backend.
///
/// Origen JSON:
/// - `GET /api/case-files/{id}/notifications/`
/// - `GET /api/notifications/`
/// - `GET /api/notifications/{id}/`
///
/// Estructura tolerante a variaciones del serializer:
/// ```json
/// {
///   "id": 42,
///   "case_file": 7,
///   "case_file_code": "EXP-2025-00123",
///   "title": "Acuerdo",
///   "body": "Texto completo de la notificación...",
///   "published_at": "2025-04-15T08:00:00Z",
///   "fetched_at": "2025-04-15T08:05:00Z",
///   "fingerprint": "sha256:..."
/// }
/// ```
class CaseNotification {
  CaseNotification({
    required this.id,
    this.caseFileId,
    this.caseFileCode,
    this.title,
    this.body,
    this.publishedAt,
    this.fetchedAt,
    this.fingerprint,
  });

  final int id;
  final int? caseFileId;
  final String? caseFileCode;
  final String? title;
  final String? body;
  final DateTime? publishedAt;
  final DateTime? fetchedAt;
  final String? fingerprint;

  String get displayTitle {
    if (title != null && title!.isNotEmpty) return title!;
    if (body != null && body!.isNotEmpty) {
      return body!.length > 60 ? '${body!.substring(0, 60)}…' : body!;
    }
    return 'Notificación #$id';
  }

  String get publishedLabel => DateFormatting.formatDateTime(publishedAt);
  String get fetchedLabel => DateFormatting.formatDateTime(fetchedAt);

  factory CaseNotification.fromJson(Map<String, dynamic> json) {
    final caseFile = json['case_file'];
    int? cfId;
    String? cfCode;
    if (caseFile is int) {
      cfId = caseFile;
    } else if (caseFile is Map<String, dynamic>) {
      cfId = caseFile['id'] as int?;
      cfCode = caseFile['code'] as String?;
    }
    return CaseNotification(
      id: json['id'] as int,
      caseFileId: cfId ?? json['case_file_id'] as int?,
      caseFileCode: cfCode ?? json['case_file_code'] as String?,
      title: (json['title'] ?? json['type']) as String?,
      body: (json['body'] ?? json['content']) as String?,
      publishedAt: DateFormatting.tryParse(
        (json['published_at'] ?? json['notification_date']) as String?,
      ),
      fetchedAt: DateFormatting.tryParse(json['fetched_at'] as String?),
      fingerprint: json['fingerprint'] as String?,
    );
  }
}
