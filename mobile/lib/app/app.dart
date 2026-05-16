import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'router.dart';
import 'theme.dart';

/// Widget raíz de la aplicación.
///
/// Lee el [GoRouter] desde el provider [routerProvider] (que depende del
/// estado de autenticación) y aplica el tema Material 3 definido en
/// [buildAppTheme].
class CjjApp extends ConsumerWidget {
  const CjjApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'CJJ Notificaciones',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      routerConfig: router,
    );
  }
}
