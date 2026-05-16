import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/members_repository.dart';
import '../models/case_file_member.dart';

/// Lista de miembros de un expediente.
/// Pantalla: CaseFileMembersScreen.
final membersListProvider = FutureProvider.autoDispose
    .family<List<CaseFileMember>, int>((ref, caseFileId) async {
  return ref.watch(membersRepositoryProvider).list(caseFileId);
});

/// Operaciones de mutación sobre miembros.
/// Pantallas: AddMemberScreen, CaseFileMembersScreen.
class MembersMutator {
  MembersMutator(this._repo, this._ref);

  final MembersRepository _repo;
  final Ref _ref;

  Future<CaseFileMember> add({
    required int caseFileId,
    required String username,
    required String role,
  }) async {
    final member = await _repo.add(
      caseFileId: caseFileId,
      username: username,
      role: role,
    );
    _ref.invalidate(membersListProvider(caseFileId));
    return member;
  }

  Future<CaseFileMember> updateRole({
    required int caseFileId,
    required int memberId,
    required String role,
  }) async {
    final updated = await _repo.updateRole(
      caseFileId: caseFileId,
      memberId: memberId,
      role: role,
    );
    _ref.invalidate(membersListProvider(caseFileId));
    return updated;
  }

  Future<void> remove({
    required int caseFileId,
    required int memberId,
  }) async {
    await _repo.remove(caseFileId: caseFileId, memberId: memberId);
    _ref.invalidate(membersListProvider(caseFileId));
  }
}

final membersMutatorProvider = Provider<MembersMutator>((ref) {
  return MembersMutator(ref.watch(membersRepositoryProvider), ref);
});
