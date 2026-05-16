import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../case_files/controllers/case_files_controllers.dart';
import '../../case_files/models/case_file_role.dart';
import '../controllers/members_controllers.dart';
import '../models/case_file_member.dart';

/// Lista de miembros de un expediente.
///
/// Endpoint: GET /api/case-files/{id}/members/
/// Acciones dependientes del rol del usuario actual sobre el expediente:
/// - owner: agregar miembro, cambiar rol, eliminar miembro.
/// - admin: agregar miembro.
/// - viewer: solo lectura.
class CaseFileMembersScreen extends ConsumerWidget {
  const CaseFileMembersScreen({super.key, required this.caseFileId});

  final int caseFileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(caseFileDetailProvider(caseFileId));
    final members = ref.watch(membersListProvider(caseFileId));
    final role = detail.maybeWhen(
      data: (cf) => cf.currentUserRole,
      orElse: () => CaseFileRole.unknown,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Miembros')),
      floatingActionButton: role.canShare
          ? FloatingActionButton.extended(
              onPressed: () =>
                  context.push('/case-files/$caseFileId/members/new'),
              icon: const Icon(Icons.person_add_alt_outlined),
              label: const Text('Agregar'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(membersListProvider(caseFileId)),
        child: members.when(
          loading: () => const LoadingView(),
          error: (e, _) => ErrorView(
            message: e.toString(),
            onRetry: () => ref.invalidate(membersListProvider(caseFileId)),
          ),
          data: (items) {
            if (items.isEmpty) {
              return const EmptyView(
                message: 'Este expediente aún no tiene miembros adicionales.',
                icon: Icons.group_outlined,
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final m = items[index];
                return _MemberTile(
                  caseFileId: caseFileId,
                  member: m,
                  currentUserRole: role,
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _MemberTile extends ConsumerWidget {
  const _MemberTile({
    required this.caseFileId,
    required this.member,
    required this.currentUserRole,
  });

  final int caseFileId;
  final CaseFileMember member;
  final CaseFileRole currentUserRole;

  Future<void> _changeRole(BuildContext context, WidgetRef ref) async {
    final selected = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('Cambiar rol de ${member.username}'),
        children: [
          for (final r in const ['admin', 'viewer'])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, r),
              child: Text(CaseFileRole.fromString(r).label),
            ),
        ],
      ),
    );
    if (selected == null) return;

    try {
      await ref.read(membersMutatorProvider).updateRole(
            caseFileId: caseFileId,
            memberId: member.id,
            role: selected,
          );
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quitar miembro'),
        content: Text('¿Quitar a ${member.username} de este expediente?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Quitar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(membersMutatorProvider).remove(
            caseFileId: caseFileId,
            memberId: member.id,
          );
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
    // Reglas UI:
    // - El owner del expediente no debería poder cambiarse/eliminar por la UI;
    //   solo se gestionan admin/viewer. El backend re-valida.
    final isOwnerMember = member.role == CaseFileRole.owner;
    final canManage =
        currentUserRole.canChangeRoles && !isOwnerMember;

    return ListTile(
      leading: CircleAvatar(
        child: Text(
          member.username.isNotEmpty
              ? member.username[0].toUpperCase()
              : '?',
        ),
      ),
      title: Text(member.username),
      subtitle: member.email != null ? Text(member.email!) : null,
      trailing: Wrap(
        spacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Chip(
            label: Text(member.role.label),
            visualDensity: VisualDensity.compact,
          ),
          if (canManage)
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'role') _changeRole(context, ref);
                if (v == 'remove') _remove(context, ref);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'role', child: Text('Cambiar rol')),
                PopupMenuItem(value: 'remove', child: Text('Quitar miembro')),
              ],
            ),
        ],
      ),
    );
  }
}
