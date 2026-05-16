import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/notifications_repository.dart';
import '../models/case_notification.dart';

/// Notificaciones globales del usuario (todas las visibles según sus
/// expedientes). Pantalla: NotificationListScreen (modo global).
final allNotificationsProvider =
    FutureProvider.autoDispose<List<CaseNotification>>((ref) async {
  return ref.watch(notificationsRepositoryProvider).listAll();
});

/// Notificaciones de un expediente específico.
/// Pantalla: NotificationListScreen (modo por expediente).
final caseFileNotificationsProvider = FutureProvider.autoDispose
    .family<List<CaseNotification>, int>((ref, caseFileId) async {
  return ref
      .watch(notificationsRepositoryProvider)
      .listByCaseFile(caseFileId);
});

/// Detalle de una notificación.
/// Pantalla: NotificationDetailScreen.
final notificationDetailProvider = FutureProvider.autoDispose
    .family<CaseNotification, int>((ref, id) async {
  return ref.watch(notificationsRepositoryProvider).getById(id);
});
