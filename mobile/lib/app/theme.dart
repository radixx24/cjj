import 'package:flutter/material.dart';

/// Construye el [ThemeData] Material 3 usado por la app.
///
/// La paleta usa un color semilla (seed) institucional. Se exponen variantes
/// `light` y `dark` para que `MaterialApp` resuelva automáticamente según el
/// modo del sistema.
ThemeData buildAppTheme(Brightness brightness) {
  const seed = Color(0xFF1B5E20); // Verde institucional CJJ
  final scheme = ColorScheme.fromSeed(
    seedColor: seed,
    brightness: brightness,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
      filled: true,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
      ),
    ),
  );
}
