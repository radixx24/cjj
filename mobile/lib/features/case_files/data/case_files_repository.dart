import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';
import '../models/case_file.dart';

/// Repository de expedientes.
///
/// Endpoints consumidos:
/// - GET    /api/case-files/        → [list]
/// - POST   /api/case-files/        → [create]
/// - GET    /api/case-files/{id}/   → [getById]
/// - PATCH  /api/case-files/{id}/   → [update]
/// - DELETE /api/case-files/{id}/   → [delete]
///
/// Toda lectura se filtra implícitamente por el usuario autenticado en el
/// backend (ver `CaseFile.objects.filter(members__user=request.user)`), por
/// lo tanto desde la app NO se envía filtro por usuario.
class CaseFilesRepository {
  CaseFilesRepository(this._api);

  final ApiClient _api;

  Future<List<CaseFile>> list() async {
    final response = await _api.get<dynamic>(ApiEndpoints.caseFiles);
    return _decodeList(response.data);
  }

  Future<CaseFile> getById(int id) async {
    final response =
        await _api.get<Map<String, dynamic>>(ApiEndpoints.caseFile(id));
    return CaseFile.fromJson(response.data ?? const {});
  }

  Future<CaseFile> create({
    required String code,
    String? title,
    String? court,
    String? description,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      ApiEndpoints.caseFiles,
      body: {
        'code': code,
        if (title != null && title.isNotEmpty) 'title': title,
        if (court != null && court.isNotEmpty) 'court': court,
        if (description != null && description.isNotEmpty)
          'description': description,
      },
    );
    return CaseFile.fromJson(response.data ?? const {});
  }

  Future<CaseFile> update(
    int id, {
    String? code,
    String? title,
    String? court,
    String? description,
  }) async {
    final body = <String, dynamic>{};
    if (code != null) body['code'] = code;
    if (title != null) body['title'] = title;
    if (court != null) body['court'] = court;
    if (description != null) body['description'] = description;

    final response = await _api.patch<Map<String, dynamic>>(
      ApiEndpoints.caseFile(id),
      body: body,
    );
    return CaseFile.fromJson(response.data ?? const {});
  }

  Future<void> delete(int id) async {
    await _api.delete<void>(ApiEndpoints.caseFile(id));
  }

  /// Tolera tanto respuestas paginadas DRF (`{"results": [...]}`) como
  /// listas planas (`[...]`).
  List<CaseFile> _decodeList(dynamic data) {
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(CaseFile.fromJson)
          .toList(growable: false);
    }
    if (data is Map<String, dynamic>) {
      final results = data['results'];
      if (results is List) {
        return results
            .whereType<Map<String, dynamic>>()
            .map(CaseFile.fromJson)
            .toList(growable: false);
      }
    }
    return const [];
  }
}

final caseFilesRepositoryProvider = Provider<CaseFilesRepository>((ref) {
  return CaseFilesRepository(ref.watch(apiClientProvider));
});
