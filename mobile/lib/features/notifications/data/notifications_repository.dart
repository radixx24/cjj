import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';
import '../models/case_notification.dart';

/// Repository de notificaciones judiciales.
///
/// Endpoints consumidos:
/// - GET /api/case-files/{id}/notifications/  → [listByCaseFile]
/// - GET /api/notifications/                  → [listAll]
/// - GET /api/notifications/{id}/             → [getById]
///
/// Importante: la app NO ejecuta scraping. Solo lee los registros que el
/// management command del backend ya persistió en la base.
class NotificationsRepository {
  NotificationsRepository(this._api);

  final ApiClient _api;

  Future<List<CaseNotification>> listByCaseFile(int caseFileId) async {
    final response = await _api.get<dynamic>(
      ApiEndpoints.caseFileNotifications(caseFileId),
    );
    return _decodeList(response.data);
  }

  Future<List<CaseNotification>> listAll() async {
    final response = await _api.get<dynamic>(ApiEndpoints.notifications);
    return _decodeList(response.data);
  }

  Future<CaseNotification> getById(int id) async {
    final response = await _api.get<Map<String, dynamic>>(
      ApiEndpoints.notification(id),
    );
    return CaseNotification.fromJson(response.data ?? const {});
  }

  List<CaseNotification> _decodeList(dynamic data) {
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(CaseNotification.fromJson)
          .toList(growable: false);
    }
    if (data is Map<String, dynamic>) {
      final results = data['results'];
      if (results is List) {
        return results
            .whereType<Map<String, dynamic>>()
            .map(CaseNotification.fromJson)
            .toList(growable: false);
      }
    }
    return const [];
  }
}

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => NotificationsRepository(ref.watch(apiClientProvider)),
);
