import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/case_files_repository.dart';
import '../models/case_file.dart';

/// Lista de expedientes del usuario autenticado.
///
/// Pantalla que lo consume: CaseFileListScreen.
/// Endpoint: GET /api/case-files/
///
/// Se usa `FutureProvider.autoDispose` para que la lista se vuelva a cargar
/// si el usuario sale y vuelve a la pantalla; combinado con
/// `ref.invalidate(caseFilesListProvider)` permite refrescar tras crear,
/// editar o eliminar un expediente.
final caseFilesListProvider =
    FutureProvider.autoDispose<List<CaseFile>>((ref) async {
  final repo = ref.watch(caseFilesRepositoryProvider);
  return repo.list();
});

/// Detalle de un expediente concreto.
///
/// Pantalla que lo consume: CaseFileDetailScreen.
/// Endpoint: GET /api/case-files/{id}/
final caseFileDetailProvider =
    FutureProvider.autoDispose.family<CaseFile, int>((ref, id) async {
  final repo = ref.watch(caseFilesRepositoryProvider);
  return repo.getById(id);
});

/// Controller que expone operaciones de mutación (create/update/delete).
/// Pantallas que lo usan: CaseFileFormScreen, CaseFileDetailScreen.
class CaseFilesMutator {
  CaseFilesMutator(this._repo, this._ref);

  final CaseFilesRepository _repo;
  final Ref _ref;

  Future<CaseFile> create({
    required String code,
    String? title,
    String? court,
    String? description,
  }) async {
    final created = await _repo.create(
      code: code,
      title: title,
      court: court,
      description: description,
    );
    _ref.invalidate(caseFilesListProvider);
    return created;
  }

  Future<CaseFile> update(
    int id, {
    String? code,
    String? title,
    String? court,
    String? description,
  }) async {
    final updated = await _repo.update(
      id,
      code: code,
      title: title,
      court: court,
      description: description,
    );
    _ref.invalidate(caseFilesListProvider);
    _ref.invalidate(caseFileDetailProvider(id));
    return updated;
  }

  Future<void> delete(int id) async {
    await _repo.delete(id);
    _ref.invalidate(caseFilesListProvider);
  }
}

final caseFilesMutatorProvider = Provider<CaseFilesMutator>((ref) {
  return CaseFilesMutator(ref.watch(caseFilesRepositoryProvider), ref);
});
