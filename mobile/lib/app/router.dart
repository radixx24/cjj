import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/controllers/auth_controller.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/splash_screen.dart';
import '../features/case_files/models/case_file.dart';
import '../features/case_files/screens/case_file_detail_screen.dart';
import '../features/case_files/screens/case_file_form_screen.dart';
import '../features/case_files/screens/case_file_list_screen.dart';
import '../features/members/screens/add_member_screen.dart';
import '../features/members/screens/case_file_members_screen.dart';
import '../features/notifications/screens/notification_detail_screen.dart';
import '../features/notifications/screens/notification_list_screen.dart';
import '../features/profile/screens/profile_screen.dart';

/// Provider que construye el [GoRouter] dependiente del estado de
/// autenticación. La ruta inicial es /splash (AuthGate); la lógica de
/// `redirect` se encarga de empujar al usuario a /login o /case-files
/// según el `AuthStatus`.
final routerProvider = Provider<GoRouter>((ref) {
  final notifier = _AuthRouterNotifier(ref);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: notifier,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final loc = state.matchedLocation;

      // Mientras no se decida el estado, dejar al usuario en /splash.
      if (auth.status == AuthStatus.unknown) {
        return loc == '/splash' ? null : '/splash';
      }

      final loggedIn = auth.status == AuthStatus.authenticated;
      final atAuthZone = loc == '/login' || loc == '/splash';

      if (!loggedIn && !atAuthZone) return '/login';
      if (loggedIn && atAuthZone) return '/case-files';
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: '/case-files',
        builder: (_, __) => const CaseFileListScreen(),
        routes: [
          GoRoute(
            path: 'new',
            builder: (_, __) => const CaseFileFormScreen(),
          ),
          GoRoute(
            path: ':id',
            builder: (context, state) {
              final id = int.parse(state.pathParameters['id']!);
              return CaseFileDetailScreen(caseFileId: id);
            },
            routes: [
              GoRoute(
                path: 'edit',
                builder: (context, state) {
                  final existing = state.extra as CaseFile?;
                  return CaseFileFormScreen(existing: existing);
                },
              ),
              GoRoute(
                path: 'notifications',
                builder: (context, state) {
                  final id = int.parse(state.pathParameters['id']!);
                  return NotificationListScreen(caseFileId: id);
                },
              ),
              GoRoute(
                path: 'members',
                builder: (context, state) {
                  final id = int.parse(state.pathParameters['id']!);
                  return CaseFileMembersScreen(caseFileId: id);
                },
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters['id']!);
                      return AddMemberScreen(caseFileId: id);
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, __) => const NotificationListScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (context, state) {
              final id = int.parse(state.pathParameters['id']!);
              return NotificationDetailScreen(notificationId: id);
            },
          ),
        ],
      ),
      GoRoute(
        path: '/profile',
        builder: (_, __) => const ProfileScreen(),
      ),
    ],
  );
});

/// Pequeño adaptador para que GoRouter se refresque ante cambios en el
/// [AuthController]. Sin esto, las redirecciones por logout/expiración no
/// se evaluarían hasta la siguiente navegación manual.
class _AuthRouterNotifier extends ChangeNotifier {
  _AuthRouterNotifier(Ref ref) {
    ref.listen(
      authControllerProvider,
      (_, __) => notifyListeners(),
      fireImmediately: false,
    );
  }
}
