import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../controllers/case_files_controllers.dart';
import '../models/case_file.dart';

/// Pantalla principal tras el login. Lista los expedientes asociados al
/// usuario autenticado.
///
/// Endpoint: GET /api/case-files/ (filtrado por backend).
/// Estados manejados: cargando, error, vacío, lista.
/// Acciones: refrescar (pull-to-refresh), abrir detalle, crear nuevo,
/// abrir perfil.
class CaseFileListScreen extends ConsumerWidget {
  const CaseFileListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(caseFilesListProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis expedientes'),
        actions: [
          IconButton(
            tooltip: 'Notificaciones recientes',
            onPressed: () => context.push('/notifications'),
            icon: const Icon(Icons.notifications_outlined),
          ),
          IconButton(
            tooltip: 'Cuenta',
            onPressed: () => context.push('/profile'),
            icon: const Icon(Icons.account_circle_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/case-files/new'),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo'),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(caseFilesListProvider),
        child: async.when(
          loading: () => const LoadingView(message: 'Cargando expedientes…'),
          error: (e, _) => ErrorView(
            message: e.toString(),
            onRetry: () => ref.invalidate(caseFilesListProvider),
          ),
          data: (items) {
            if (items.isEmpty) {
              return EmptyView(
                message: 'Aún no tiene expedientes asociados.',
                icon: Icons.folder_outlined,
                action: FilledButton.icon(
                  onPressed: () => context.push('/case-files/new'),
                  icon: const Icon(Icons.add),
                  label: const Text('Registrar expediente'),
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.only(top: 8, bottom: 80),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final cf = items[index];
                return _CaseFileTile(caseFile: cf);
              },
            );
          },
        ),
      ),
    );
  }
}

class _CaseFileTile extends StatelessWidget {
  const _CaseFileTile({required this.caseFile});

  final CaseFile caseFile;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const CircleAvatar(child: Icon(Icons.folder_outlined)),
      title: Text(caseFile.displayTitle),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(caseFile.code),
          if (caseFile.court != null) Text(caseFile.court!),
        ],
      ),
      trailing: Chip(
        label: Text(caseFile.currentUserRole.label),
        visualDensity: VisualDensity.compact,
      ),
      onTap: () => context.push('/case-files/${caseFile.id}'),
    );
  }
}
