import 'package:flutter/material.dart';

/// Vista de carga reutilizable.
///
/// Usada por: CaseFileListScreen, CaseFileDetailScreen, NotificationListScreen,
/// NotificationDetailScreen, CaseFileMembersScreen, ProfileScreen y por el
/// AuthGate durante la carga inicial de tokens.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          if (message != null) ...[
            const SizedBox(height: 16),
            Text(message!, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}
