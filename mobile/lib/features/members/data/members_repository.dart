import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';
import '../models/case_file_member.dart';

/// Repository de miembros de un expediente.
///
/// Endpoints consumidos:
/// - GET    /api/case-files/{id}/members/                → [list]
/// - POST   /api/case-files/{id}/members/                → [add]
/// - PATCH  /api/case-files/{id}/members/{member_id}/    → [updateRole]
/// - DELETE /api/case-files/{id}/members/{member_id}/    → [remove]
class MembersRepository {
  MembersRepository(this._api);

  final ApiClient _api;

  Future<List<CaseFileMember>> list(int caseFileId) async {
    final response = await _api.get<dynamic>(ApiEndpoints.members(caseFileId));
    final data = response.data;
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(CaseFileMember.fromJson)
          .toList(growable: false);
    }
    if (data is Map<String, dynamic>) {
      final results = data['results'];
      if (results is List) {
        return results
            .whereType<Map<String, dynamic>>()
            .map(CaseFileMember.fromJson)
            .toList(growable: false);
      }
    }
    return const [];
  }

  Future<CaseFileMember> add({
    required int caseFileId,
    required String username,
    required String role,
  }) async {
    final response = await _api.post<Map<String, dynamic>>(
      ApiEndpoints.members(caseFileId),
      body: {
        'username': username,
        'role': role,
      },
    );
    return CaseFileMember.fromJson(response.data ?? const {});
  }

  Future<CaseFileMember> updateRole({
    required int caseFileId,
    required int memberId,
    required String role,
  }) async {
    final response = await _api.patch<Map<String, dynamic>>(
      ApiEndpoints.member(caseFileId, memberId),
      body: {'role': role},
    );
    return CaseFileMember.fromJson(response.data ?? const {});
  }

  Future<void> remove({
    required int caseFileId,
    required int memberId,
  }) async {
    await _api.delete<void>(ApiEndpoints.member(caseFileId, memberId));
  }
}

final membersRepositoryProvider = Provider<MembersRepository>((ref) {
  return MembersRepository(ref.watch(apiClientProvider));
});
