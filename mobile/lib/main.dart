import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';

/// Punto de entrada de la aplicación.
///
/// Solo realiza tres tareas:
/// 1. Garantiza el binding de Flutter antes de tocar plataformas nativas
///    (necesario porque `flutter_secure_storage` accede al keystore de
///    Android durante la primera lectura).
/// 2. Envuelve el árbol en un [ProviderScope] de Riverpod.
/// 3. Delega toda la configuración (router, tema, locale) en [CjjApp].
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: CjjApp(),
    ),
  );
}
