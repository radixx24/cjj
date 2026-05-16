import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../controllers/case_files_controllers.dart';
import '../models/case_file.dart';
import '../models/case_file_role.dart';

/// Pantalla de detalle de un expediente.
///
/// Endpoint: GET /api/case-files/{id}/
/// Acciones disponibles (filtradas por rol del usuario sobre el expediente):
/// - Ver notificaciones (todos los roles)
/// - Ver miembros (todos los roles)
/// - Editar (owner, admin)
/// - Compartir (owner, admin) → navega a AddMemberScreen
/// - Eliminar (solo owner)
class CaseFileDetailScreen extends ConsumerWidget {
  const CaseFileDetailScreen({super.key, required this.caseFileId});

  final int caseFileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(caseFileDetailProvider(caseFileId));
    return Scaffold(
      appBar: AppBar(title: const Text('Expediente')),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          message: e.toString(),
          onRetry: () => ref.invalidate(caseFileDetailProvider(caseFileId)),
        ),
        data: (cf) => _DetailBody(caseFile: cf),
      ),
    );
  }
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({required this.caseFile});

  final CaseFile caseFile;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar expediente'),
        content: Text(
          '¿Está seguro de eliminar el expediente ${caseFile.code}? '
          'Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await ref.read(caseFilesMutatorProvider).delete(caseFile.id);
      if (context.mounted) {
        context.pop();
      }
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = caseFile.currentUserRole;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        caseFile.displayTitle,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    Chip(label: Text(role.label)),
                  ],
                ),
                const SizedBox(height: 8),
                _Field(label: 'Código', value: caseFile.code),
                if (caseFile.court != null)
                  _Field(label: 'Juzgado', value: caseFile.court!),
                if (caseFile.description != null &&
                    caseFile.description!.isNotEmpty)
                  _Field(label: 'Descripción', value: caseFile.description!),
                _Field(label: 'Creado', value: caseFile.createdLabel),
                _Field(label: 'Actualizado', value: caseFile.updatedLabel),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          icon: const Icon(Icons.notifications_outlined),
          label: const Text('Ver notificaciones'),
          onPressed: () =>
              context.push('/case-files/${caseFile.id}/notifications'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.group_outlined),
          label: const Text('Miembros'),
          onPressed: () => context.push('/case-files/${caseFile.id}/members'),
        ),
        if (role.canEdit) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Editar expediente'),
            onPressed: () =>
                context.push('/case-files/${caseFile.id}/edit', extra: caseFile),
          ),
        ],
        if (role.canShare) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.person_add_alt_outlined),
            label: const Text('Compartir / agregar miembro'),
            onPressed: () =>
                context.push('/case-files/${caseFile.id}/members/new'),
          ),
        ],
        if (role.canDelete) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Eliminar expediente'),
            onPressed: () => _confirmDelete(context, ref),
          ),
        ],
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 2),
          Text(value, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}
