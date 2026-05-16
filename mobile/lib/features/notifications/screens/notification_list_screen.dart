import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/empty_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../controllers/notifications_controllers.dart';
import '../models/case_notification.dart';

/// Listado de notificaciones.
///
/// Dos modos:
/// - Global (`caseFileId == null`): GET /api/notifications/
/// - Por expediente (`caseFileId != null`): GET /api/case-files/{id}/notifications/
///
/// Estados: cargando, error con reintento, vacío, lista. Tap → detalle.
class NotificationListScreen extends ConsumerWidget {
  const NotificationListScreen({super.key, this.caseFileId});

  final int? caseFileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = caseFileId == null
        ? ref.watch(allNotificationsProvider)
        : ref.watch(caseFileNotificationsProvider(caseFileId!));

    void refresh() {
      if (caseFileId == null) {
        ref.invalidate(allNotificationsProvider);
      } else {
        ref.invalidate(caseFileNotificationsProvider(caseFileId!));
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          caseFileId == null ? 'Notificaciones' : 'Notificaciones del expediente',
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async => refresh(),
        child: async.when(
          loading: () => const LoadingView(),
          error: (e, _) => ErrorView(message: e.toString(), onRetry: refresh),
          data: (items) {
            if (items.isEmpty) {
              return const EmptyView(
                message: 'No hay notificaciones registradas todavía.',
                icon: Icons.notifications_none_outlined,
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) =>
                  _NotificationTile(notification: items[index]),
            );
          },
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification});

  final CaseNotification notification;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const CircleAvatar(
        child: Icon(Icons.notifications_outlined),
      ),
      title: Text(notification.displayTitle),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (notification.caseFileCode != null)
            Text('Expediente: ${notification.caseFileCode}'),
          Text('Fecha: ${notification.publishedLabel}'),
        ],
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push('/notifications/${notification.id}'),
    );
  }
}
