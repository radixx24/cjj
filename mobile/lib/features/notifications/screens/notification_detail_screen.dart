import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../controllers/notifications_controllers.dart';

/// Detalle de una notificación judicial.
///
/// Endpoint: GET /api/notifications/{id}/
/// Solo lectura; la app no permite editar notificaciones, ya que son
/// generadas por el scraper en el backend.
class NotificationDetailScreen extends ConsumerWidget {
  const NotificationDetailScreen({super.key, required this.notificationId});

  final int notificationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(notificationDetailProvider(notificationId));
    return Scaffold(
      appBar: AppBar(title: const Text('Detalle de notificación')),
      body: async.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          message: e.toString(),
          onRetry: () =>
              ref.invalidate(notificationDetailProvider(notificationId)),
        ),
        data: (n) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              n.displayTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            if (n.caseFileCode != null) ...[
              _Row(label: 'Expediente', value: n.caseFileCode!),
            ],
            _Row(label: 'Publicada', value: n.publishedLabel),
            _Row(label: 'Capturada', value: n.fetchedLabel),
            if (n.fingerprint != null)
              _Row(label: 'Fingerprint', value: n.fingerprint!),
            const Divider(height: 32),
            Text(
              n.body ?? 'Sin contenido disponible.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
